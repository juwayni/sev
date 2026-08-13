import { Hono } from 'hono';
import type { AppEnv } from '../types';
import { userToJson, getUserById, type UserRow } from '../db';
import { notifyNewLike, notifyMutualMatch } from '../services/notifications';

const likes = new Hono<AppEnv>();

/**
 * POST /like/:id
 * Likes a user. Triggers mutual match if reciprocal like exists.
 */
likes.post('/like/:id', async (c) => {
  const fromId = c.get('userId');
  const toId = parseInt(c.req.param('id'), 10);
  const db = c.env.DB;

  if (toId === fromId) {
    return c.json({ success: false, message: 'You cannot like yourself' }, 400);
  }

  // 1. Get current user and target user
  const me = await getUserById(db, fromId);
  const target = await getUserById(db, toId);

  if (!me || !target) {
    return c.json({ success: false, message: 'User not found' }, 404);
  }

  // 2. Insert or update the like row in database
  await db
    .prepare(
      `INSERT INTO likes (from_id, to_id, type) VALUES (?, ?, 'like')
       ON CONFLICT(from_id, to_id) DO UPDATE SET type = 'like'`
    )
    .bind(fromId, toId)
    .run();

  // 3. Check for reciprocal like
  const reciprocal = await db
    .prepare("SELECT type FROM likes WHERE from_id = ? AND to_id = ? AND type = 'like'")
    .bind(toId, fromId)
    .first<{ type: string }>();

  const isMatch = !!reciprocal;

  if (isMatch) {
    // Trigger mutual match notifications via Telegram Bot
    if (me.telegram_id && target.telegram_id) {
      c.executionCtx.waitUntil(
        notifyMutualMatch(
          c.env,
          me.telegram_id,
          target.telegram_id,
          me.name,
          target.name,
          me.username || undefined,
          target.username || undefined
        )
      );
    }
  } else {
    // Notify the target user of a new like
    if (target.telegram_id) {
      c.executionCtx.waitUntil(
        notifyNewLike(c.env, target.telegram_id, me.name)
      );
    }
  }

  return c.json({
    success: true,
    is_match: isMatch,
    message: isMatch ? "It's a Match!" : "Profile liked successfully",
  });
});

/**
 * POST /pass/:id
 * Explicitly pass a profile. Excludes them from discovery feeds.
 */
likes.post('/pass/:id', async (c) => {
  const fromId = c.get('userId');
  const toId = parseInt(c.req.param('id'), 10);
  const db = c.env.DB;

  await db
    .prepare(
      `INSERT INTO likes (from_id, to_id, type) VALUES (?, ?, 'pass')
       ON CONFLICT(from_id, to_id) DO UPDATE SET type = 'pass'`
    )
    .bind(fromId, toId)
    .run();

  return c.json({ success: true, message: 'Passed successfully' });
});

/**
 * POST /unlike/:id
 * Removes a like or pass.
 */
likes.post('/unlike/:id', async (c) => {
  const fromId = c.get('userId');
  const toId = parseInt(c.req.param('id'), 10);
  const db = c.env.DB;

  await db
    .prepare('DELETE FROM likes WHERE from_id = ? AND to_id = ?')
    .bind(fromId, toId)
    .run();

  return c.json({ success: true, message: 'Interaction removed' });
});

/**
 * GET /likeme
 * List of users who liked current user.
 * Supports premium gating: hides/blurs avatars or names if not premium.
 */
likes.get('/likeme', async (c) => {
  const userId = c.get('userId');
  const db = c.env.DB;

  const me = await getUserById(db, userId);
  if (!me) {
    return c.json({ success: false, message: 'User not found' }, 404);
  }

  const { results: rawLikerRows } = await db
    .prepare(
      `SELECT u.* FROM likes l
       JOIN users u ON u.id = l.from_id
       WHERE l.to_id = ? AND l.type = 'like' AND u.is_banned = 0
       ORDER BY l.created_at DESC LIMIT 50`
    )
    .bind(userId)
    .all<UserRow>();

  const isMePremium = me.is_premium === 1;

  const mappedLikers = rawLikerRows.map((row) => {
    const data = userToJson(row);
    if (!isMePremium) {
      // Premium gating: blur avatar or mask details for non-premium users
      return {
        id: data.id,
        name: 'Someone',
        birth_date: null,
        city: 'Nearby',
        avatar: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&q=80&w=250&blur=80', // heavily blurred fallback
        isPremium: data.isPremium,
        isBlurred: true,
      };
    }
    return {
      ...data,
      isBlurred: false,
    };
  });

  return c.json({
    success: true,
    results: mappedLikers,
    is_premium: isMePremium,
  });
});

export default likes;
