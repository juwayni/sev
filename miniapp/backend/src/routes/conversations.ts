import { Hono } from 'hono';
import type { AppEnv } from '../types';
import { userToJson, type UserRow } from '../db';

const conversations = new Hono<AppEnv>();

/**
 * GET /conversations
 * Lists all mutual matches of the logged-in user.
 * Reuses the `/conversations` endpoint path to map cleanly into the Matches screen.
 */
conversations.get('/conversations', async (c) => {
  const userId = c.get('userId');
  const db = c.env.DB;

  const { results: rawMatches } = await db
    .prepare(
      `SELECT u.*, l1.created_at AS matched_at FROM likes l1
       JOIN likes l2 ON l1.from_id = l2.to_id AND l1.to_id = l2.from_id
       JOIN users u ON u.id = l1.to_id
       WHERE l1.from_id = ? AND l1.type = 'like' AND l2.type = 'like' AND u.is_banned = 0
       ORDER BY l1.created_at DESC LIMIT 100`
    )
    .bind(userId)
    .all<UserRow & { matched_at: string }>();

  const results = rawMatches.map((row) => ({
    id: row.id,
    user: userToJson(row),
    matched_at: row.matched_at,
  }));

  return c.json({
    success: true,
    results,
  });
});

export default conversations;
