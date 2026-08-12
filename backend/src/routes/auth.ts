import { Hono } from 'hono';
import type { AppEnv } from '../types';
import { hashPassword, verifyPassword, signAppToken, verifyGoogleIdToken } from '../auth';
import { userToJson, getUserById, type UserRow } from '../db';

const auth = new Hono<AppEnv>();

/**
 * POST /user/login
 * Body (email/password): { email, password }
 * Body (Google):          { google: true, id_token }
 *
 * Matches lib/providers/user_provider.dart's login() and googleLogin().
 */
auth.post('/user/login', async (c) => {
  const body = await c.req.json<{ email?: string; password?: string; google?: boolean; id_token?: string }>();
  const db = c.env.DB;

  let user: UserRow | null = null;

  if (body.google && body.id_token) {
    let profile;
    try {
      profile = await verifyGoogleIdToken(body.id_token, c.env);
    } catch (e) {
      return c.json({ success: false, message: 'Google doğrulaması başarısız' }, 401);
    }

    user = await db.prepare('SELECT * FROM users WHERE google_id = ? OR email = ?')
      .bind(profile.sub, profile.email)
      .first<UserRow>();

    if (!user) {
      // No account yet — the Flutter RegisterProvider.quickRegister() flow
      // handles first-time signup separately (POST /user/create); tell the
      // client so it can route to registration instead of silently
      // fabricating a half-empty account here.
      return c.json({ success: false, message: 'Hesap bulunamadı, lütfen kayıt olun', needs_register: true }, 404);
    }

    // Backfill google_id if this account was originally email/password.
    if (!user.google_id) {
      await db.prepare('UPDATE users SET google_id = ? WHERE id = ?').bind(profile.sub, user.id).run();
    }
  } else {
    if (!body.email || !body.password) {
      return c.json({ success: false, message: 'E-posta ve şifre gerekli' }, 400);
    }

    user = await db.prepare('SELECT * FROM users WHERE email = ?').bind(body.email).first<UserRow>();
    if (!user || !user.password_hash || !user.password_salt) {
      return c.json({ success: false, message: 'Hatalı e-posta veya şifre' }, 401);
    }

    const ok = await verifyPassword(body.password, user.password_hash, user.password_salt);
    if (!ok) {
      return c.json({ success: false, message: 'Hatalı e-posta veya şifre' }, 401);
    }
  }

  if (user.is_banned) {
    return c.json({ success: false, message: 'Hesabınız askıya alınmış' }, 403);
  }

  await db.prepare("UPDATE users SET last_login = datetime('now') WHERE id = ?").bind(user.id).run();

  const token = await signAppToken(user.id, c.env.JWT_SECRET);
  return c.json({ success: true, ...userToJson(user, { includeToken: token }) });
});

/**
 * POST /user/create
 * Multipart form (see RegisterProvider.quickRegister): device_id, name,
 * email, google_id_token (optional — see below), password, telephone,
 * gender, like_gender, desireds[], about, avatar (file), city, country,
 * birth_date, interests[], images[].
 *
 * If `google_id_token` is present, it's cryptographically verified the
 * same way POST /user/login verifies it — email/name/google_id are then
 * taken from the *verified* token, never from the raw `email`/`name` form
 * fields, since those are trivially spoofable client input. Password is
 * optional in this case (Google-authenticated accounts don't need one).
 */
auth.post('/user/create', async (c) => {
  const db = c.env.DB;
  const form = await c.req.formData();

  let email = (form.get('email') as string) || '';
  let name = (form.get('name') as string) || '';
  const password = (form.get('password') as string) || '';
  let googleId: string | null = null;

  const googleIdToken = (form.get('google_id_token') as string) || '';
  if (googleIdToken) {
    try {
      const profile = await verifyGoogleIdToken(googleIdToken, c.env);
      email = profile.email;
      name = profile.name || name;
      googleId = profile.sub;
    } catch (e) {
      return c.json({ success: false, message: 'Google doğrulaması başarısız' }, 401);
    }
  }

  if (!email || !name) {
    return c.json({ success: false, message: 'İsim ve e-posta gerekli' }, 400);
  }
  if (!googleId && !password) {
    return c.json({ success: false, message: 'Şifre gerekli' }, 400);
  }

  const existing = await db
    .prepare('SELECT id FROM users WHERE email = ? OR (google_id IS NOT NULL AND google_id = ?)')
    .bind(email, googleId)
    .first();
  if (existing) {
    return c.json({ success: false, message: 'Bu e-posta zaten kayıtlı' }, 409);
  }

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

  const { hash, salt } = password ? await hashPassword(password) : { hash: null, salt: null };

  const interests = JSON.stringify(form.getAll('interests').length ? form.getAll('interests') : form.getAll('interests[]'));
  const gender = parseInt((form.get('gender') as string) || '0', 10);
  const likeGender = parseInt((form.get('like_gender') as string) || '0', 10);

  const inserted = await db
    .prepare(
      `INSERT INTO users (email, google_id, password_hash, password_salt, name, telephone, gender, like_gender,
        about, avatar, city, country, birth_date, interests, credit)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 100)
       RETURNING *`,
    )
    .bind(
      email,
      googleId,
      hash,
      salt,
      name,
      (form.get('telephone') as string) || '',
      gender,
      likeGender,
      (form.get('about') as string) || '',
      avatarUrl,
      (form.get('city') as string) || '',
      (form.get('country') as string) || '',
      (form.get('birth_date') as string) || null,
      interests,
    )
    .first<UserRow>();

  const deviceId = (form.get('device_id') as string) || '';
  if (deviceId) {
    await db
      .prepare('INSERT OR IGNORE INTO devices (user_id, device_id) VALUES (?, ?)')
      .bind(inserted!.id, deviceId)
      .run();
  }

  const token = await signAppToken(inserted!.id, c.env.JWT_SECRET);
  return c.json({ success: true, ...userToJson(inserted!, { includeToken: token }) });
});

/** POST /user/device — registers this device's push token for notifications. */
auth.post('/user/device', async (c) => {
  const userId = c.get('userId');
  const body = await c.req.json<{ device_id: string; push_token?: string; platform?: string }>();

  await c.env.DB
    .prepare(
      `INSERT INTO devices (user_id, device_id, push_token, platform) VALUES (?, ?, ?, ?)
       ON CONFLICT(user_id, device_id) DO UPDATE SET push_token = excluded.push_token, platform = excluded.platform`,
    )
    .bind(userId, body.device_id, body.push_token || null, body.platform || '')
    .run();

  return c.json({ success: true, message: 'Cihaz kaydedildi' });
});

/** POST /user/device/logout — clears this device's push token. */
auth.post('/user/device/logout', async (c) => {
  const userId = c.get('userId');
  await c.env.DB.prepare('UPDATE devices SET push_token = NULL WHERE user_id = ?').bind(userId).run();
  return c.json({ success: true, message: 'Çıkış yapıldı' });
});

export default auth;
