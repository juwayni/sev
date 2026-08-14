import { Hono } from 'hono';
import type { AppEnv } from '../types';
import { COSTS } from '../types';
import { userToJson, getUserById, type UserRow } from '../db';

const stories = new Hono<AppEnv>();

type StoryRow = {
  id: number;
  user_id: number;
  media: string;
  ctype: string;
  created_at: string;
  expires_at: string;
};

/** GET /storylists — active (non-expired) stories, grouped by user, newest first. */
stories.get('/storylists', async (c) => {
  const { results } = await c.env.DB
    .prepare(
      `SELECT s.*, u.name as u_name, u.avatar as u_avatar FROM stories s
       JOIN users u ON u.id = s.user_id
       WHERE s.expires_at > datetime('now') AND u.is_banned = 0
       ORDER BY s.created_at DESC`,
    )
    .all<StoryRow & { u_name: string; u_avatar: string }>();

  // Group by user for the story-preview strip.
  const byUser = new Map<number, { user: { id: number; name: string; avatar: string }; stories: unknown[] }>();
  for (const row of results) {
    if (!byUser.has(row.user_id)) {
      byUser.set(row.user_id, {
        user: { id: row.user_id, name: row.u_name, avatar: row.u_avatar },
        stories: [],
      });
    }
    byUser.get(row.user_id)!.stories.push({
      id: row.id,
      media: row.media,
      ctype: row.ctype,
      created_at: row.created_at,
    });
  }

  return c.json({ success: true, results: [...byUser.values()] });
});

/** POST /story — uploads a new story (image or video), 24h expiry. Costs COSTS.story credits. */
stories.post('/story', async (c) => {
  const userId = c.get('userId');
  const db = c.env.DB;

  const user = await getUserById(db, userId);
  if (!user) return c.json({ success: false, message: 'User not found' }, 404);
  if (user.credit < COSTS.story) {
    return c.json({ success: false, message: 'Insufficient credits', credit: user.credit }, 402);
  }

  const form = await c.req.formData();
  const file = form.get('media');
  if (file == null || typeof file === 'string') {
    return c.json({ success: false, message: 'Media file is missing' }, 400);
  }
  const fileTyped = file as unknown as File;

  const isVideo = (fileTyped.type || '').startsWith('video/');
  const ext = isVideo ? 'mp4' : 'jpg';
  const key = `stories/${userId}/${crypto.randomUUID()}.${ext}`;
  await c.env.MEDIA_BUCKET.put(key, await fileTyped.arrayBuffer(), {
    httpMetadata: { contentType: fileTyped.type || 'image/jpeg' },
  });
  const mediaUrl = `${c.env.PUBLIC_MEDIA_BASE_URL}/${key}`;

  await db
    .prepare(
      `INSERT INTO stories (user_id, media, ctype, expires_at)
       VALUES (?, ?, ?, datetime('now', '+24 hours'))`,
    )
    .bind(userId, mediaUrl, isVideo ? 'video' : 'image')
    .run();

  await db.prepare('UPDATE users SET credit = credit - ? WHERE id = ?').bind(COSTS.story, userId).run();

  return c.json({ success: true, message: 'Story published successfully' });
});

/** POST /story/watch/:id — marks a story as viewed by the current user. */
stories.post('/story/watch/:id', async (c) => {
  const userId = c.get('userId');
  const storyId = parseInt(c.req.param('id'), 10);
  await c.env.DB
    .prepare('INSERT OR IGNORE INTO story_views (story_id, user_id) VALUES (?, ?)')
    .bind(storyId, userId)
    .run();
  return c.json({ success: true });
});

export default stories;
