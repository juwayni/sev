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
  // Check if premium subscription is expired
  const isPremiumActive = u.is_premium === 1 && (!u.premium_end || new Date(u.premium_end.replace(' ', 'T') + 'Z') > new Date());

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
    isPremium: isPremiumActive,
    isbot: !!u.is_bot,
    verified: u.verified,
    instagram: u.instagram,
    is_online: !!u.is_online,
    last_seen_at: u.last_seen_at,
  };
}

export async function getUserById(db: D1Database, id: number): Promise<UserRow | null> {
  const row = await db.prepare('SELECT * FROM users WHERE id = ?').bind(id).first<UserRow>();
  if (!row) return null;

  // Self-healing check for expired premium subscriptions
  if (row.is_premium === 1 && row.premium_end && new Date(row.premium_end.replace(' ', 'T') + 'Z') < new Date()) {
    console.log(`User ${id} premium subscription expired. Self-healing DB update.`);
    await db.prepare('UPDATE users SET is_premium = 0 WHERE id = ?').bind(id).run();
    row.is_premium = 0;
  }

  return row;
}

export async function touchLastSeen(db: D1Database, userId: number, online: boolean) {
  await db
    .prepare("UPDATE users SET last_seen_at = datetime('now'), is_online = ? WHERE id = ?")
    .bind(online ? 1 : 0, userId)
    .run();
}

/**
 * Atomic and idempotent Credit Ledger transaction helper.
 * Prevents double-spending/duplicate actions using unique constraint on reference_id.
 */
export async function addCreditTransaction(
  db: D1Database,
  userId: number,
  amount: number,
  type: 'purchase' | 'gift' | 'promotion' | 'refund' | 'premium' | 'adjustment',
  referenceType: 'stars_payment' | 'gift_send' | 'story_post' | 'sign_up' | 'admin',
  referenceId: string
): Promise<{ success: boolean; balanceAfter: number; message?: string }> {
  try {
    // 1. Check if reference_id already exists to ensure idempotency
    const existing = await db
      .prepare('SELECT balance_after FROM credit_transactions WHERE reference_id = ?')
      .bind(referenceId)
      .first<{ balance_after: number }>();

    if (existing) {
      console.log(`Credit transaction with referenceId ${referenceId} already applied. Returning cached balance.`);
      return { success: true, balanceAfter: existing.balance_after, message: 'Transaction already processed' };
    }

    // 2. Fetch current balance
    const user = await db.prepare('SELECT credit FROM users WHERE id = ?').bind(userId).first<{ credit: number }>();
    if (!user) {
      return { success: false, balanceAfter: 0, message: 'User not found' };
    }

    const currentBalance = user.credit;
    const balanceAfter = currentBalance + amount;

    if (balanceAfter < 0) {
      return { success: false, balanceAfter: currentBalance, message: 'Insufficient balance' };
    }

    // 3. Insert ledger entry and update user balance atomically
    await db.batch([
      db.prepare('UPDATE users SET credit = ? WHERE id = ?').bind(balanceAfter, userId),
      db.prepare(
        `INSERT INTO credit_transactions (user_id, amount, type, reference_type, reference_id, balance_after)
         VALUES (?, ?, ?, ?, ?, ?)`
      ).bind(userId, amount, type, referenceType, referenceId, balanceAfter)
    ]);

    return { success: true, balanceAfter };
  } catch (e: any) {
    console.error('Error adding credit transaction ledger entry:', e);
    // Double safety check for unique constraints
    if (e.message?.includes('UNIQUE constraint failed')) {
      const existing = await db
        .prepare('SELECT balance_after FROM credit_transactions WHERE reference_id = ?')
        .bind(referenceId)
        .first<{ balance_after: number }>();
      if (existing) {
        return { success: true, balanceAfter: existing.balance_after, message: 'Transaction already processed' };
      }
    }
    return { success: false, balanceAfter: 0, message: 'Ledger transaction failed' };
  }
}
