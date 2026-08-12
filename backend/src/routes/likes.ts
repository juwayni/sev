import { Hono } from 'hono';
import type { AppEnv } from '../types';
import { userToJson, type UserRow } from '../db';
import { broadcastToChannel } from '../hub';

const likes = new Hono<AppEnv>();

/** POST /like/:id — likes a user; reports back whether it's a mutual match. */
likes.post('/like/:id', async (c) => {
  const fromId = c.get('userId');
  const toId = parseInt(c.req.param('id'), 10);
  if (toId === fromId) return c.json({ success: false, message: 'Kendinizi beğenemezsiniz' }, 400);

  await c.env.DB
    .prepare(
      `INSERT INTO likes (from_id, to_id, type) VALUES (?, ?, 'like')
       ON CONFLICT(from_id, to_id) DO UPDATE SET type = 'like'`,
    )
    .bind(fromId, toId)
    .run();

  const reciprocal = await c.env.DB
    .prepare("SELECT 1 FROM likes WHERE from_id = ? AND to_id = ? AND type = 'like'")
    .bind(toId, fromId)
    .first();

  const isMatch = !!reciprocal;

  if (isMatch) {
    // Notify the other user in realtime if they have the app open.
    await broadcastToChannel(c.env, `chats.${toId}`, 'MatchEvent', { user_id: fromId });
  }

  return c.json({ success: true, is_match: isMatch, message: isMatch ? 'Eşleştiniz!' : 'Beğenildi' });
});

/** POST /unlike/:id */
likes.post('/unlike/:id', async (c) => {
  const fromId = c.get('userId');
  const toId = parseInt(c.req.param('id'), 10);
  await c.env.DB.prepare('DELETE FROM likes WHERE from_id = ? AND to_id = ?').bind(fromId, toId).run();
  return c.json({ success: true });
});

/** POST /pass/:id — explicit "not interested", excludes from future feeds. */
likes.post('/pass/:id', async (c) => {
  const fromId = c.get('userId');
  const toId = parseInt(c.req.param('id'), 10);
  await c.env.DB
    .prepare(
      `INSERT INTO likes (from_id, to_id, type) VALUES (?, ?, 'pass')
       ON CONFLICT(from_id, to_id) DO UPDATE SET type = 'pass'`,
    )
    .bind(fromId, toId)
    .run();
  return c.json({ success: true });
});

/** GET /likeme — users who liked me (and I haven't matched with yet). */
likes.get('/likeme', async (c) => {
  const userId = c.get('userId');
  const { results } = await c.env.DB
    .prepare(
      `SELECT u.* FROM likes l JOIN users u ON u.id = l.from_id
       WHERE l.to_id = ? AND l.type = 'like' ORDER BY l.created_at DESC LIMIT 50`,
    )
    .bind(userId)
    .all<UserRow>();
  return c.json({ success: true, results: results.map((u) => userToJson(u)) });
});

export default likes;
