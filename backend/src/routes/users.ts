import { Hono } from 'hono';
import type { AppEnv } from '../types';
import { COSTS } from '../types';
import { userToJson, getUserById, type UserRow } from '../db';
import { haversineKm, latDeltaForRadius, lonDeltaForRadius } from '../geo';

const users = new Hono<AppEnv>();

/** GET /user/my — current user's profile. */
users.get('/user/my', async (c) => {
  const user = await getUserById(c.env.DB, c.get('userId'));
  if (!user) return c.json({ success: false, message: 'Kullanıcı bulunamadı' }, 404);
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

  return c.json({ success: true, message: 'Profil güncellendi', ...userToJson(updated!) });
});

/** POST /user/credit — spends credit for a paid feature. Body: { credit }. */
users.post('/user/credit', async (c) => {
  const userId = c.get('userId');
  const body = await c.req.json<{ credit: number }>();
  const cost = Math.max(0, Math.floor(body.credit || 0));

  const user = await getUserById(c.env.DB, userId);
  if (!user) return c.json({ success: false, message: 'Kullanıcı bulunamadı' }, 404);

  if (user.credit < cost) {
    return c.json({ success: false, message: 'Yetersiz kredi', credit: user.credit }, 402);
  }

  const updated = await c.env.DB
    .prepare('UPDATE users SET credit = credit - ? WHERE id = ? RETURNING credit')
    .bind(cost, userId)
    .first<{ credit: number }>();

  return c.json({ success: true, credit: updated!.credit });
});

/** GET /app — app-wide config: credit costs (kept in sync with UtilProvider defaults). */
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

/** GET /randoms — the Home discovery feed, with the same filters DataProvider sends. */
users.get('/randoms', async (c) => {
  const userId = c.get('userId');
  const q = c.req.query();
  const me = await getUserById(c.env.DB, userId);
  if (!me) return c.json({ success: false, message: 'Kullanıcı bulunamadı' }, 404);

  const conditions = ['id != ?', 'is_banned = 0'];
  const params: unknown[] = [userId];

  if (q.gender !== undefined && q.gender !== '') {
    conditions.push('gender = ?');
    params.push(parseInt(q.gender, 10));
  }
  if (q.city) {
    conditions.push('city = ?');
    params.push(q.city);
  }
  if (q.age_start && q.age_end) {
    const ageStart = parseInt(q.age_start, 10);
    const ageEnd = parseInt(q.age_end, 10);

    // Guard against malformed/non-numeric query params — an invalid value
    // passed into SQLite's date() modifier (e.g. "date('now','-NaN years')")
    // throws a runtime error rather than just failing to filter.
    if (Number.isFinite(ageStart) && Number.isFinite(ageEnd) && ageStart >= 0 && ageEnd >= ageStart) {
      // birth_date is a date-only value (no time-of-day), so this is exact
      // to the day — the maximum precision meaningful here, since we never
      // store a birth *time*. SQLite's date() modifier correctly accounts
      // for leap years and variable month lengths.
      conditions.push("birth_date <= date('now', ?)");
      params.push(`-${ageStart} years`);
      conditions.push("birth_date >= date('now', ?)");
      params.push(`-${ageEnd} years`);
    }
  }

  // Exclude users already liked/passed by me, and users who already
  // liked/passed me is fine to still show (mutual discovery), so we only
  // filter on *my* outgoing likes/passes.
  conditions.push('id NOT IN (SELECT to_id FROM likes WHERE from_id = ?)');
  params.push(userId);

  const sql = `SELECT * FROM users WHERE ${conditions.join(' AND ')} ORDER BY RANDOM() LIMIT 30`;
  const { results } = await c.env.DB.prepare(sql).bind(...params).all<UserRow>();

  return c.json({ success: true, results: results.map((u) => userToJson(u)) });
});

/** GET /nearbys — same feed, ordered by true great-circle distance if lat/long are set. */
users.get('/nearbys', async (c) => {
  const userId = c.get('userId');
  const me = await getUserById(c.env.DB, userId);
  if (!me) return c.json({ success: false, message: 'Kullanıcı bulunamadı' }, 404);

  if (me.lat == null || me.long == null) {
    return c.json({ success: true, results: [] });
  }

  // Search out to 100km — wide enough to reliably find candidates outside
  // dense cities, small enough to keep the bounding box cheap. Widen this
  // (or add pagination / a "search wider" retry) if you expect a sparse
  // user base.
  const RADIUS_KM = 100;
  const latDelta = latDeltaForRadius(RADIUS_KM);
  const lonDelta = lonDeltaForRadius(RADIUS_KM, me.lat);

  // A lat/long bounding box is a cheap, index-friendly SQL pre-filter —
  // SQLite has no trig functions to compute exact distance directly, so we
  // narrow the candidate set here, then rank by *true* haversine distance
  // in application code below (accurate at any scale/latitude, unlike a
  // flat squared-distance approximation which distorts near the poles and
  // across large longitude spans).
  const { results } = await c.env.DB
    .prepare(
      `SELECT * FROM users
       WHERE id != ? AND is_banned = 0 AND lat IS NOT NULL AND long IS NOT NULL
         AND lat BETWEEN ? AND ? AND long BETWEEN ? AND ?
       LIMIT 500`,
    )
    .bind(userId, me.lat - latDelta, me.lat + latDelta, me.long - lonDelta, me.long + lonDelta)
    .all<UserRow>();

  const withDistance = results
    .map((u) => ({ user: u, distanceKm: haversineKm(me.lat!, me.long!, u.lat!, u.long!) }))
    .filter((x) => x.distanceKm <= RADIUS_KM)
    .sort((a, b) => a.distanceKm - b.distanceKm)
    .slice(0, 30);

  return c.json({
    success: true,
    results: withDistance.map((x) => ({ ...userToJson(x.user), distance_km: Math.round(x.distanceKm * 10) / 10 })),
  });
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
       WHERE v.to_id = ? ORDER BY v.created_at DESC LIMIT 50`,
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
  return c.json({ success: true, message: 'Rapor alındı' });
});

users.post('/report/user/banned', async (c) => {
  // Reports whether the current user has been banned by moderation.
  const user = await getUserById(c.env.DB, c.get('userId'));
  return c.json({ success: true, banned: !!user?.is_banned });
});

export default users;
