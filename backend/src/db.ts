import type { Bindings } from './types';

export type UserRow = {
  id: number;
  telegram_id: string | null;
  username: string | null;
  first_name: string | null;
  last_name: string | null;
  language_code: string | null;
  name: string;
  telephone: string;
  gender: number;
  like_gender: number;
  birth_date: string | null;
  about: string;
  avatar: string;
  city: string;
  country: string;
  lat: number | null;
  long: number | null;
  credit: number;
  is_premium: number;
  premium_end: string | null;
  is_bot: number;
  usergroup: string | null;
  verified: number | null;
  instagram: string | null;
  interests: string;
  images: string;
  last_login: string | null;
  last_seen_at: string | null;
  is_online: number;
  is_banned: number;
  created_at: string;
};

/**
 * Shapes a DB user row into what the frontend expects.
 */
export function userToJson(u: UserRow, opts: { includeToken?: string } = {}) {
  return {
    id: u.id,
    telegram_id: u.telegram_id,
    username: u.username,
    first_name: u.first_name,
    last_name: u.last_name,
    language_code: u.language_code,
    credit: u.credit,
    premium_end: u.premium_end,
    name: u.name,
    telephone: u.telephone,
    gender: u.gender,
    birth_date: u.birth_date,
    like_gender: u.like_gender,
    about: u.about,
    avatar: u.avatar,
    token: opts.includeToken ?? '',
    city: u.city,
    country: u.country,
    lat: u.lat,
    long: u.long,
    last_login: u.last_login,
    interests: JSON.parse(u.interests || '[]'),
    images: JSON.parse(u.images || '[]'),
    usergroup: u.usergroup,
    isPremium: !!u.is_premium,
    isbot: !!u.is_bot,
    verified: u.verified,
    instagram: u.instagram,
    is_online: !!u.is_online,
    last_seen_at: u.last_seen_at,
  };
}

export async function getUserById(db: D1Database, id: number): Promise<UserRow | null> {
  const row = await db.prepare('SELECT * FROM users WHERE id = ?').bind(id).first<UserRow>();
  return row ?? null;
}

export async function touchLastSeen(db: D1Database, userId: number, online: boolean) {
  await db
    .prepare("UPDATE users SET last_seen_at = datetime('now'), is_online = ? WHERE id = ?")
    .bind(online ? 1 : 0, userId)
    .run();
}
