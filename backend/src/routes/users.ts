import { Hono } from 'hono';
import type { AppEnv } from '../types';
import { COSTS, GIFTS } from '../types';
import { userToJson, getUserById, type UserRow, addCreditTransaction } from '../db';
import { sendTelegramBotMessage } from '../services/telegram';

const users = new Hono<AppEnv>();

/** GET /user/my — current user's profile. */
users.get('/user/my', async (c) => {
  const user = await getUserById(c.env.DB, c.get('userId'));
  if (!user) return c.json({ success: false, message: 'User not found' }, 404);
  return c.json({ success: true, ...userToJson(user) });
});

/** POST /user/update — multipart profile edit. */
users.post('/user/update', async (c) => {
  const userId = c.get('userId');
  const db = c.env.DB;
  const contentType = c.req.header('Content-Type') || '';

  const fields: Record<string, string | null> = {};
  let avatarUrl: string | undefined;

  if (contentType.includes('multipart/form-data')) {
    const form = await c.req.formData();
    for (const key of ['name', 'about', 'city', 'country', 'telephone', 'instagram']) {
      const v = form.get(key);
      if (v != null) fields[key] = v as string;
    }
    const avatarFile = form.get('avatar');
    if (avatarFile != null && typeof avatarFile !== 'string') {
      const avatarFileTyped = avatarFile as unknown as File;
      const key = `avatars/${crypto.randomUUID()}.jpg`;
      await c.env.MEDIA_BUCKET.put(key, await avatarFileTyped.arrayBuffer(), {
        httpMetadata: { contentType: avatarFileTyped.type || 'image/jpeg' },
      });
      avatarUrl = `${c.env.PUBLIC_MEDIA_BASE_URL}/${key}`;
    }
  } else {
    const body = await c.req.json<Record<string, string>>();
    Object.assign(fields, body);
  }

  const sets: string[] = [];
  const values: unknown[] = [];
  for (const [k, v] of Object.entries(fields)) {
    sets.push(`${k} = ?`);
    values.push(v);
  }
  if (avatarUrl) {
    sets.push('avatar = ?');
    values.push(avatarUrl);
  }
  if (sets.length === 0) {
    const user = await getUserById(db, userId);
    return c.json({ success: true, ...userToJson(user!) });
  }

  values.push(userId);
  const updated = await db
    .prepare(`UPDATE users SET ${sets.join(', ')} WHERE id = ? RETURNING *`)
    .bind(...values)
    .first<UserRow>();

  return c.json({ success: true, message: 'Profile updated successfully', ...userToJson(updated!) });
});

/** POST /user/credit — spends credit for a paid feature using Credit Ledger. */
users.post('/user/credit', async (c) => {
  const userId = c.get('userId');
  const body = await c.req.json<{ credit: number; action_type?: string; reference_id?: string }>();
  const cost = Math.max(0, Math.floor(body.credit || 0));
  const actionType = body.action_type || 'story_post';
  const referenceId = body.reference_id || `spend_${userId}_${Date.now()}`;

  const ledgerResult = await addCreditTransaction(
    c.env.DB,
    userId,
    -cost,
    'premium',
    actionType as any,
    referenceId
  );

  if (!ledgerResult.success) {
    return c.json({ success: false, message: ledgerResult.message || 'Ledger entry failed' }, 402);
  }

  return c.json({ success: true, credit: ledgerResult.balanceAfter });
});

/** GET /gifts/catalog — authoritative gift list. */
users.get('/gifts/catalog', (c) => {
  const list = Object.entries(GIFTS).map(([id, gift]) => ({
    id,
    name: gift.name,
    price: gift.price,
    enabled: true,
  }));
  return c.json({ success: true, results: list });
});

/** POST /gifts/send — sends a backend-authoritative gift to another user. */
users.post('/gifts/send', async (c) => {
  const fromId = c.get('userId');
  const body = await c.req.json<{ to_id: number; gift_id: string }>();
  const db = c.env.DB;

  const toId = body.to_id;
  const giftId = body.gift_id;

  if (!toId || !giftId) {
    return c.json({ success: false, message: 'Recipient and gift selection are required' }, 400);
  }

  if (fromId === toId) {
    return c.json({ success: false, message: 'You cannot send a gift to yourself' }, 400);
  }

  // 1. Get sender, recipient, and gift pricing
  const me = await getUserById(db, fromId);
  const target = await getUserById(db, toId);
  const gift = GIFTS[giftId];

  if (!me || !target) {
    return c.json({ success: false, message: 'User not found' }, 404);
  }

  if (me.is_banned || target.is_banned) {
    return c.json({ success: false, message: 'Account is suspended' }, 403);
  }

  if (!gift) {
    return c.json({ success: false, message: 'Selected gift does not exist' }, 400);
  }

  // 2. Perform credit deduction using Credit Ledger
  const referenceId = `gift_send:${fromId}:${toId}:${giftId}:${Date.now()}`;
  const ledgerResult = await addCreditTransaction(
    db,
    fromId,
    -gift.price,
    'gift',
    'gift_send',
    referenceId
  );

  if (!ledgerResult.success) {
    return c.json({ success: false, message: ledgerResult.message || 'Insufficient balance' }, 402);
  }

  // 3. Record received gift
  await db
    .prepare('INSERT INTO user_gifts (from_id, to_id, gift_id) VALUES (?, ?, ?)')
    .bind(fromId, toId, giftId)
    .run();

  // 4. Send Telegram Bot Notification to the recipient
  const botToken = c.env.TELEGRAM_BOT_TOKEN;
  if (botToken && target.telegram_id && botToken !== 'YOUR_TELEGRAM_BOT_TOKEN' && botToken !== 'YOUR_BOT_TOKEN') {
    const text = `🎁 <b>${me.name}</b> sent you a <b>${gift.name}</b>!\n\nOpen Sevgilim to view your gifts.`;
    const replyMarkup = {
      inline_keyboard: [
        [
          {
            text: 'View Gift',
            url: `https://t.me/${c.env.GOOGLE_WEB_CLIENT_ID || 'SevgilimBot'}?startapp=profile_${fromId}`,
          },
        ],
      ],
    };
    c.executionCtx.waitUntil(
      sendTelegramBotMessage(botToken, target.telegram_id, text, replyMarkup)
    );
  }

  return c.json({
    success: true,
    message: 'Gift sent successfully',
    credit: ledgerResult.balanceAfter,
  });
});

/** GET /user/gifts — retrieves received gifts of the current user. */
users.get('/user/gifts', async (c) => {
  const userId = c.get('userId');
  const { results } = await c.env.DB
    .prepare(
      `SELECT g.id, g.gift_id, g.created_at, u.name as from_name, u.avatar as from_avatar, u.id as from_id
       FROM user_gifts g
       JOIN users u ON u.id = g.from_id
       WHERE g.to_id = ?
       ORDER BY g.created_at DESC`
    )
    .bind(userId)
    .all();

  const giftsMapped = results.map((row: any) => {
    const giftDetail = GIFTS[row.gift_id] || { name: 'Gift', price: 0 };
    return {
      id: row.id,
      gift_id: row.gift_id,
      name: giftDetail.name,
      created_at: row.created_at,
      from_user: {
        id: row.from_id,
        name: row.from_name,
        avatar: row.from_avatar,
      },
    };
  });

  return c.json({ success: true, results: giftsMapped });
});

/** GET /app — app-wide config. */
users.get('/app', async (c) => {
  return c.json({
    success: true,
    costs: {
      message_cost: COSTS.message,
      image_show_cost: COSTS.image_show,
      image_send_cost: COSTS.image_send,
      video_show_cost: COSTS.video_show,
      video_send_cost: COSTS.video_send,
      voice_send_cost: COSTS.voice_send,
    },
  });
});

/** GET /interests, GET /desireds — static lookup lists. */
users.get('/interests', async (c) => {
  const { results } = await c.env.DB.prepare('SELECT id, name FROM interests').all();
  return c.json({ success: true, results });
});

users.get('/desireds', async (c) => {
  const { results } = await c.env.DB.prepare('SELECT id, name FROM desireds').all();
  return c.json({ success: true, results });
});

/** POST /visit/:id — records a profile visit. */
users.post('/visit/:id', async (c) => {
  const fromId = c.get('userId');
  const toId = parseInt(c.req.param('id'), 10);
  await c.env.DB.prepare('INSERT INTO visits (from_id, to_id) VALUES (?, ?)').bind(fromId, toId).run();
  return c.json({ success: true });
});

/** GET /visitors — who visited my profile recently. */
users.get('/visitors', async (c) => {
  const userId = c.get('userId');
  const { results } = await c.env.DB
    .prepare(
      `SELECT u.* FROM visits v JOIN users u ON u.id = v.from_id
       WHERE v.to_id = ? AND u.is_banned = 0 ORDER BY v.created_at DESC LIMIT 50`,
    )
    .bind(userId)
    .all<UserRow>();
  return c.json({ success: true, results: results.map((u) => userToJson(u)) });
});

/** POST /report/profile/:id and POST /report/user/banned */
users.post('/report/profile/:id', async (c) => {
  const fromId = c.get('userId');
  const toId = parseInt(c.req.param('id'), 10);
  const body = await c.req.json<{ reason?: string }>().catch(() => ({}) as { reason?: string });
  await c.env.DB
    .prepare('INSERT INTO reports (from_id, to_id, reason) VALUES (?, ?, ?)')
    .bind(fromId, toId, body.reason || '')
    .run();
  return c.json({ success: true, message: 'Report received successfully' });
});

users.post('/report/user/banned', async (c) => {
  const user = await getUserById(c.env.DB, c.get('userId'));
  return c.json({ success: true, banned: !!user?.is_banned });
});

export default users;
