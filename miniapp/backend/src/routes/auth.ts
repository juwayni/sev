import { Hono } from 'hono';
import type { AppEnv } from '../types';
import { validateTelegramInitData, type TelegramUser } from '../services/telegram';
import { signAppToken } from '../auth';
import { userToJson, type UserRow } from '../db';

const auth = new Hono<AppEnv>();

/**
 * Parsed user fallback for simulated/unverified environments.
 */
function parseTelegramUserUnsafe(initData: string): TelegramUser | null {
  try {
    const params = new URLSearchParams(initData);
    const userStr = params.get('user');
    if (!userStr) return null;
    return JSON.parse(userStr) as TelegramUser;
  } catch {
    return null;
  }
}

/**
 * POST /user/login
 * Body: { telegram_init_data }
 */
auth.post('/user/login', async (c) => {
  const body = await c.req.json<{ telegram_init_data?: string }>();
  const initData = body.telegram_init_data || '';
  const db = c.env.DB;

  if (!initData) {
    return c.json({ success: false, message: 'Telegram init data is required' }, 400);
  }

  // Cryptographically validate the init data
  let tgUser: TelegramUser | null = null;
  const botToken = c.env.TELEGRAM_BOT_TOKEN;

  if (botToken && botToken !== 'YOUR_TELEGRAM_BOT_TOKEN' && botToken !== 'YOUR_BOT_TOKEN') {
    tgUser = await validateTelegramInitData(initData, botToken);
  } else {
    // For local development and fallback testing, parse unsafely
    console.warn('Using unverified/unsafe parsing for Telegram initData because TELEGRAM_BOT_TOKEN is not set.');
    tgUser = parseTelegramUserUnsafe(initData);
  }

  if (!tgUser) {
    return c.json({ success: false, message: 'Telegram verification failed' }, 401);
  }

  // Find the dating user row by telegram_id
  const user = await db
    .prepare('SELECT * FROM users WHERE telegram_id = ?')
    .bind(String(tgUser.id))
    .first<UserRow>();

  if (!user) {
    // Return needs_register: true so frontend redirects to registration screen
    return c.json({ success: false, message: 'Profile not found. Registration required.', needs_register: true }, 404);
  }

  if (user.is_banned) {
    return c.json({ success: false, message: 'This account has been suspended' }, 403);
  }

  // Update last login
  await db
    .prepare("UPDATE users SET last_login = datetime('now'), is_online = 1 WHERE id = ?")
    .bind(user.id)
    .run();

  const token = await signAppToken(user.id, c.env.JWT_SECRET);
  return c.json({ success: true, ...userToJson(user, { includeToken: token }) });
});

/**
 * POST /user/create
 * Multipart form: name, birth_date, gender, like_gender, city, country, about, avatar (file), telegram_init_data
 */
auth.post('/user/create', async (c) => {
  const db = c.env.DB;
  const form = await c.req.formData();

  const initData = (form.get('telegram_init_data') as string) || '';
  if (!initData) {
    return c.json({ success: false, message: 'Telegram init data is required' }, 400);
  }

  // Cryptographically validate
  let tgUser: TelegramUser | null = null;
  const botToken = c.env.TELEGRAM_BOT_TOKEN;

  if (botToken && botToken !== 'YOUR_TELEGRAM_BOT_TOKEN' && botToken !== 'YOUR_BOT_TOKEN') {
    tgUser = await validateTelegramInitData(initData, botToken);
  } else {
    tgUser = parseTelegramUserUnsafe(initData);
  }

  if (!tgUser) {
    return c.json({ success: false, message: 'Telegram verification failed' }, 401);
  }

  const name = (form.get('name') as string) || tgUser.first_name || '';
  const birthDate = (form.get('birth_date') as string) || null;
  const gender = parseInt((form.get('gender') as string) || '0', 10);
  const likeGender = parseInt((form.get('like_gender') as string) || '0', 10);
  const city = (form.get('city') as string) || '';
  const country = (form.get('country') as string) || '';
  const about = (form.get('about') as string) || '';

  if (!name) {
    return c.json({ success: false, message: 'Name is required' }, 400);
  }

  // Check if user already exists
  const existing = await db
    .prepare('SELECT id FROM users WHERE telegram_id = ?')
    .bind(String(tgUser.id))
    .first();

  if (existing) {
    return c.json({ success: false, message: 'Account already registered' }, 409);
  }

  // Upload avatar to R2 if provided
  let avatarUrl = '';
  const avatarFile = form.get('avatar');
  if (avatarFile != null && typeof avatarFile !== 'string') {
    const avatarFileTyped = avatarFile as unknown as File;
    const key = `avatars/${crypto.randomUUID()}.jpg`;
    await c.env.MEDIA_BUCKET.put(key, await avatarFileTyped.arrayBuffer(), {
      httpMetadata: { contentType: avatarFileTyped.type || 'image/jpeg' },
    });
    avatarUrl = `${c.env.PUBLIC_MEDIA_BASE_URL}/${key}`;
  }

  // Create new user row
  const inserted = await db
    .prepare(
      `INSERT INTO users (
        telegram_id, username, first_name, last_name, language_code,
        name, gender, like_gender, birth_date, about, avatar, city, country, credit
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 100)
      RETURNING *`
    )
    .bind(
      String(tgUser.id),
      tgUser.username || null,
      tgUser.first_name || null,
      tgUser.last_name || null,
      tgUser.language_code || null,
      name,
      gender,
      likeGender,
      birthDate,
      about,
      avatarUrl,
      city,
      country
    )
    .first<UserRow>();

  if (!inserted) {
    return c.json({ success: false, message: 'Database insertion failed' }, 500);
  }

  const token = await signAppToken(inserted.id, c.env.JWT_SECRET);
  return c.json({ success: true, ...userToJson(inserted, { includeToken: token }) });
});

export default auth;
