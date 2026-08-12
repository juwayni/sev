import type { Bindings } from './types';

export type UserRow = {
  id: number;
  email: string | null;
  google_id: string | null;
  password_hash: string | null;
  password_salt: string | null;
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

/** Shapes a DB user row into exactly what UserModel.fromMap() in the Flutter
 * app expects (see lib/models/user_model.dart). */
export function userToJson(u: UserRow, opts: { includeToken?: string } = {}) {
  return {
    id: u.id,
    credit: u.credit,
    premium_end: u.premium_end,
    name: u.name,
    email: u.email,
    telephone: u.telephone,
    gender: u.gender,
    birth_date: u.birth_date,
    like_gender: u.like_gender,
    about: u.about,
    avatar: u.avatar,
    token: opts.includeToken ?? '',
    city: u.city,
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
    // Extra presence fields the app can optionally read (see
    // FIXES_APPLIED.md's presence section on the frontend side).
    is_online: !!u.is_online,
    last_seen_at: u.last_seen_at,
  };
}

export type MessageRow = {
  id: number;
  conversation_id: number;
  from_id: number;
  to_id: number;
  ctype: string;
  message: string;
  media: string;
  is_censored: number;
  read_at: string | null;
  created_at: string;
};

/** Shapes a DB message row into what MessageModel.fromMap() expects. `pos`
 * is deliberately omitted here — the client always derives it itself
 * (copyWith(pos: ...)) relative to the logged-in user, per chat_detail's
 * existing convention. */
export function messageToJson(m: MessageRow) {
  return {
    id: m.id,
    conversation_id: m.conversation_id,
    from_id: m.from_id,
    to_id: m.to_id,
    ctype: m.ctype,
    message: m.message,
    media: m.media,
    created_at_human: humanizeDate(m.created_at),
    read_at: m.read_at,
    created_at: m.created_at,
    is_censored: !!m.is_censored,
  };
}

export function humanizeDate(iso: string): string {
  try {
    const d = new Date(iso.replace(' ', 'T') + 'Z');
    return d.toLocaleString('tr-TR');
  } catch {
    return iso;
  }
}

export async function getUserById(db: D1Database, id: number): Promise<UserRow | null> {
  const row = await db.prepare('SELECT * FROM users WHERE id = ?').bind(id).first<UserRow>();
  return row ?? null;
}

export async function touchLastSeen(db: D1Database, userId: number, online: boolean) {
  await db
    .prepare('UPDATE users SET last_seen_at = datetime(\'now\'), is_online = ? WHERE id = ?')
    .bind(online ? 1 : 0, userId)
    .run();
}

/** Finds (or creates) the single conversation between two users. The app
 * addresses conversations by "the other user's id", so we always store the
 * pair normalized (smaller id first) and return the real conversation id. */
export async function findOrCreateConversation(db: D1Database, userA: number, userB: number): Promise<number> {
  const u1 = Math.min(userA, userB);
  const u2 = Math.max(userA, userB);

  const existing = await db
    .prepare('SELECT id FROM conversations WHERE user1_id = ? AND user2_id = ?')
    .bind(u1, u2)
    .first<{ id: number }>();

  if (existing) return existing.id;

  const inserted = await db
    .prepare('INSERT INTO conversations (user1_id, user2_id) VALUES (?, ?) RETURNING id')
    .bind(u1, u2)
    .first<{ id: number }>();

  return inserted!.id;
}
