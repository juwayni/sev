import { Hono } from 'hono';
import type { AppEnv } from '../types';
import { COSTS, GIFTS } from '../types';
import { userToJson, messageToJson, getUserById, findOrCreateConversation, humanizeDate, type UserRow, type MessageRow } from '../db';
import { broadcastToChannel } from '../hub';
import { sendPushToDevices } from '../fcm';

const conversations = new Hono<AppEnv>();

/** GET /conversations — chat list. Each entry's `id` is the OTHER user's id
 * (see ChatModel in the Flutter app), not the internal conversations.id —
 * the app has exactly one thread per user pair, so this is unambiguous. */
conversations.get('/conversations', async (c) => {
  const userId = c.get('userId');
  const db = c.env.DB;

  const { results: convRows } = await db
    .prepare('SELECT * FROM conversations WHERE user1_id = ? OR user2_id = ?')
    .bind(userId, userId)
    .all<{ id: number; user1_id: number; user2_id: number; created_at: string }>();

  const chatResults = [];
  for (const conv of convRows) {
    const otherId = conv.user1_id === userId ? conv.user2_id : conv.user1_id;
    const other = await getUserById(db, otherId);
    if (!other) continue;

    const last = await db
      .prepare('SELECT * FROM messages WHERE conversation_id = ? ORDER BY created_at DESC LIMIT 1')
      .bind(conv.id)
      .first<MessageRow>();

    const unread = await db
      .prepare('SELECT COUNT(*) as n FROM messages WHERE conversation_id = ? AND to_id = ? AND read_at IS NULL')
      .bind(conv.id, userId)
      .first<{ n: number }>();

    chatResults.push({
      id: otherId,
      user1: conv.user1_id,
      user2: conv.user2_id,
      unread_count: unread?.n ?? 0,
      created_at_human: humanizeDate(conv.created_at),
      user: userToJson(other),
      last: last ? messageToJson(last) : null,
    });
  }

  return c.json({ success: true, results: chatResults });
});

/** GET /conversations/:id — message history with user :id (auto-creates
 * the conversation on first contact, matching how the client opens a chat
 * straight from a profile before any messages exist). Also marks unread
 * messages from them as read. */
conversations.get('/conversations/:id', async (c) => {
  const userId = c.get('userId');
  const otherId = parseInt(c.req.param('id'), 10);
  const db = c.env.DB;

  const convId = await findOrCreateConversation(db, userId, otherId);

  const { results } = await db
    .prepare('SELECT * FROM messages WHERE conversation_id = ? ORDER BY created_at ASC LIMIT 200')
    .bind(convId)
    .all<MessageRow>();

  await db
    .prepare("UPDATE messages SET read_at = datetime('now') WHERE conversation_id = ? AND to_id = ? AND read_at IS NULL")
    .bind(convId, userId)
    .run();

  return c.json({ success: true, results: results.map(messageToJson) });
});

/**
 * POST /conversations/:id — sends a message to user :id.
 * - multipart/form-data with `ctype` + `media` file  -> image/video/voice
 * - JSON { ctype: 'text', message }                   -> plain text (incl. GIFT_ prefix)
 *
 * Applies credit costs per COSTS, deducts them, persists the message,
 * broadcasts it in realtime to the recipient, and returns the resulting
 * credit balance (which ChatDetailProvider._updateCreditFromResponse syncs
 * into the UI).
 */
conversations.post('/conversations/:id', async (c) => {
  const fromId = c.get('userId');
  const toId = parseInt(c.req.param('id'), 10);
  const db = c.env.DB;

  const me = await getUserById(db, fromId);
  const recipient = await getUserById(db, toId);
  if (!me || !recipient) return c.json({ success: false, message: 'Kullanıcı bulunamadı' }, 404);

  const contentType = c.req.header('Content-Type') || '';
  let ctype = 'text';
  let messageText = '';
  let mediaUrl = '';
  let cost = COSTS.message;

  if (contentType.includes('multipart/form-data')) {
    const form = await c.req.formData();
    ctype = ((form.get('ctype') as string) || 'image').toLowerCase();
    const file = form.get('media');

    if (file == null || typeof file === 'string') {
      return c.json({ success: false, message: 'Medya dosyası eksik' }, 400);
    }
    const fileTyped = file as unknown as File;

    cost = ctype === 'video' ? COSTS.video_send : ctype === 'voice' ? COSTS.voice_send : COSTS.image_send;

    if (me.credit < cost) {
      return c.json({ success: false, message: 'Yetersiz kredi', credit: me.credit }, 402);
    }

    const ext = ctype === 'video' ? 'mp4' : ctype === 'voice' ? 'm4a' : 'jpg';
    const key = `chat/${fromId}_${toId}/${crypto.randomUUID()}.${ext}`;
    await c.env.MEDIA_BUCKET.put(key, await fileTyped.arrayBuffer(), {
      httpMetadata: { contentType: fileTyped.type || `application/octet-stream` },
    });
    mediaUrl = `${c.env.PUBLIC_MEDIA_BASE_URL}/${key}`;
  } else {
    const body = await c.req.json<{ ctype?: string; message?: string }>();
    ctype = body.ctype || 'text';
    messageText = body.message || '';

    if (!messageText.trim()) {
      return c.json({ success: false, message: 'Mesaj boş olamaz' }, 400);
    }

    // Gift messages use the `GIFT_{id}` convention the chat UI already
    // recognizes (see ChatModel.getLastMessageWidget / chat_detail.dart).
    // Price is looked up server-side — never trust a client-supplied price.
    if (messageText.startsWith('GIFT_')) {
      const giftId = messageText.replace('GIFT_', '');
      const gift = GIFTS[giftId];
      if (!gift) return c.json({ success: false, message: 'Geçersiz hediye' }, 400);
      cost = gift.price;
    }

    if (me.credit < cost) {
      return c.json({ success: false, message: 'Yetersiz kredi', credit: me.credit }, 402);
    }
  }

  const convId = await findOrCreateConversation(db, fromId, toId);

  const inserted = await db
    .prepare(
      `INSERT INTO messages (conversation_id, from_id, to_id, ctype, message, media)
       VALUES (?, ?, ?, ?, ?, ?) RETURNING *`,
    )
    .bind(convId, fromId, toId, ctype, messageText, mediaUrl)
    .first<MessageRow>();

  const updatedUser = await db
    .prepare('UPDATE users SET credit = credit - ? WHERE id = ? RETURNING credit')
    .bind(cost, fromId)
    .first<{ credit: number }>();

  const messageJson = messageToJson(inserted!);

  // Push it to the recipient in realtime if their chat screen is open.
  await broadcastToChannel(c.env, `room.${fromId < toId ? `${fromId}-${toId}` : `${toId}-${fromId}`}`, 'CreateMessageEvent', messageJson);
  // Also nudge their chat list (unread count, last message preview).
  await broadcastToChannel(c.env, `chats.${toId}`, 'ConversationEvent', { conversation_id: convId, other_id: fromId });

  // Push notification — only when the recipient isn't actively connected
  // (is_online is kept current by ChatHub's WebSocket presence tracking).
  // If they're online they'll see it arrive live via the socket events
  // above already, so a push would just be a redundant/annoying duplicate.
  if (!recipient.is_online) {
    c.executionCtx.waitUntil(
      sendMessagePush(c.env, { fromId, fromName: me.name, toId, ctype, messageText, convId }),
    );
  }

  return c.json({ success: true, info: messageJson, credit: updatedUser!.credit });
});

/** Builds and sends the push notification for a newly-sent message, to
 * every device the recipient is registered on. Runs via waitUntil so it
 * never delays the send response — a failed/slow push must not hold up
 * message delivery. */
async function sendMessagePush(
  env: AppEnv['Bindings'],
  opts: { fromId: number; fromName: string; toId: number; ctype: string; messageText: string; convId: number },
) {
  const { results: deviceRows } = await env.DB
    .prepare('SELECT push_token FROM devices WHERE user_id = ? AND push_token IS NOT NULL')
    .bind(opts.toId)
    .all<{ push_token: string }>();

  const tokens = deviceRows.map((d) => d.push_token).filter(Boolean);
  if (tokens.length === 0) return;

  let body: string;
  if (opts.ctype === 'text' && opts.messageText.startsWith('GIFT_')) {
    body = 'Sana bir hediye gönderdi! 🎁';
  } else if (opts.ctype === 'image') {
    body = 'Bir fotoğraf gönderdi 📷';
  } else if (opts.ctype === 'video') {
    body = 'Bir video gönderdi 🎥';
  } else if (opts.ctype === 'voice') {
    body = 'Sesli mesaj gönderdi 🎤';
  } else {
    body = opts.messageText;
  }

  await sendPushToDevices(env, tokens, {
    title: opts.fromName,
    body,
    data: { type: 'chat_message', conversation_id: String(opts.convId), from_id: String(opts.fromId) },
  });
}

export default conversations;
