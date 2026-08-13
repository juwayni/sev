import { Hono } from 'hono';
import type { AppEnv } from '../types';
import { COSTS } from '../types';
import { userToJson, getUserById, type UserRow } from '../db';

const users = new Hono<AppEnv>();

/** GET /user/my — current user's profile. */
users.get('/user/my', async (c) => {
  const user = await getUserById(c.env.DB, c.get('userId'));
  if (!user) return c.json({ success: false, message: 'User not found' }, 404);
  return c.json({ success: true, ...userToJson(user) });
});

/** POST /user/update — multipart profile edit (about, city, interests, images, etc). */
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

/** POST /user/credit — spends credit for a paid feature. Body: { credit }. */
users.post('/user/credit', async (c) => {
  const userId = c.get('userId');
  const body = await c.req.json<{ credit: number }>();
  const cost = Math.max(0, Math.floor(body.credit || 0));

  const user = await getUserById(c.env.DB, userId);
  if (!user) return c.json({ success: false, message: 'User not found' }, 404);

  if (user.credit < cost) {
    return c.json({ success: false, message: 'Insufficient credits', credit: user.credit }, 402);
  }

  const updated = await c.env.DB
    .prepare('UPDATE users SET credit = credit - ? WHERE id = ? RETURNING credit')
    .bind(cost, userId)
    .first<{ credit: number }>();

  return c.json({ success: true, credit: updated!.credit });
});

/** GET /app — app-wide config: credit costs. */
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

/** GET /interests, GET /desireds — static lookup lists for registration/filters. */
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
