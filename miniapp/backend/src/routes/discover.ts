import { Hono } from 'hono';
import type { AppEnv } from '../types';
import { userToJson, type UserRow } from '../db';
import { haversineKm } from '../geo';

const discover = new Hono<AppEnv>();

/**
 * GET /discover
 * Query parameters:
 *  - tab: 'recommended' | 'nearby' | 'new' | 'active'
 *  - page: number (default 1)
 *  - limit: number (default 10)
 */
discover.get('/discover', async (c) => {
  const userId = c.get('userId');
  const db = c.env.DB;

  const tab = c.req.query('tab') || 'recommended';
  const page = Math.max(1, parseInt(c.req.query('page') || '1', 10));
  const limit = Math.max(1, Math.min(50, parseInt(c.req.query('limit') || '10', 10)));
  const offset = (page - 1) * limit;

  // 1. Get current user's profile and preferences
  const me = await db
    .prepare('SELECT * FROM users WHERE id = ?')
    .bind(userId)
    .first<UserRow>();

  if (!me) {
    return c.json({ success: false, message: 'User not found' }, 404);
  }

  // 2. Build SQL conditions for discovery
  const conditions = [
    'id != ?',
    'is_banned = 0',
    'avatar != ""',
    'name != ""',
    'birth_date IS NOT NULL',
  ];
  const params: unknown[] = [userId];

  // Exclude users already liked or passed by the current user
  conditions.push('id NOT IN (SELECT to_id FROM likes WHERE from_id = ?)');
  params.push(userId);

  // Respect gender preferences (Mutual Compatibility Check)
  // Current user's preference
  if (me.like_gender === 0 || me.like_gender === 1) {
    conditions.push('gender = ?');
    params.push(me.like_gender);
  }
  // Target user's preference must include current user's gender
  conditions.push('(like_gender = ? OR like_gender = 2)');
  params.push(me.gender);

  // Respect age preference if set (or use a broad default 18-99)
  // Let's check if the query contains age filters, else use defaults
  const ageStart = 18;
  const ageEnd = 99;
  conditions.push("birth_date <= date('now', ?)");
  params.push(`-${ageStart} years`);
  conditions.push("birth_date >= date('now', ?)");
  params.push(`-${ageEnd} years`);

  // Bounding box filter for nearby tab
  let isNearbySearch = tab === 'nearby' && me.lat !== null && me.long !== null;
  if (isNearbySearch) {
    conditions.push('lat IS NOT NULL AND long IS NOT NULL');
  }

  // 3. Determine Ordering & Query
  let orderBy = 'RANDOM()';
  if (tab === 'new') {
    orderBy = 'created_at DESC';
  } else if (tab === 'active') {
    orderBy = "COALESCE(last_seen_at, '1970-01-01') DESC";
  }

  // Build the SQL query
  const whereClause = conditions.join(' AND ');
  let sql = `SELECT * FROM users WHERE ${whereClause}`;

  // If ordering by nearby, we fetch slightly more profiles and sort them in-memory
  // since SQLite does not support custom trig functions natively for haversine ordering.
  if (isNearbySearch) {
    sql += ` LIMIT 500`;
  } else {
    sql += ` ORDER BY ${orderBy} LIMIT ? OFFSET ?`;
    params.push(limit, offset);
  }

  const { results: rawRows } = await db.prepare(sql).bind(...params).all<UserRow>();

  let finalResults = rawRows.map((row) => {
    const userJsonData = userToJson(row);
    let distanceKm: number | null = null;

    if (me.lat !== null && me.long !== null && row.lat !== null && row.long !== null) {
      distanceKm = haversineKm(me.lat, me.long, row.lat, row.long);
    }

    // Mask the exact coordinates of the target user for safety/privacy
    const { lat, long, ...safeData } = userJsonData as any;

    return {
      ...safeData,
      distance_km: distanceKm !== null ? Math.round(distanceKm * 10) / 10 : null,
    };
  });

  // Handle sorting & pagination in-memory for Nearby search
  if (isNearbySearch) {
    // Sort by distance
    finalResults.sort((a, b) => (a.distance_km || 9999) - (b.distance_km || 9999));
    // Apply pagination
    finalResults = finalResults.slice(offset, offset + limit);
  }

  return c.json({
    success: true,
    results: finalResults,
    page,
    limit,
    tab,
  });
});

export default discover;
