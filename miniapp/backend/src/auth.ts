import { SignJWT, jwtVerify, createRemoteJWKSet, decodeJwt } from 'jose';
import type { Bindings } from './types';

const GOOGLE_JWKS = createRemoteJWKSet(new URL('https://www.googleapis.com/oauth2/v3/certs'));

// ---------------------------------------------------------------------------
// Password hashing — PBKDF2-SHA256 via the Web Crypto API (built into the
// Workers runtime, no extra dependency needed).
// ---------------------------------------------------------------------------

function bufToHex(buf: ArrayBuffer): string {
  return [...new Uint8Array(buf)].map((b) => b.toString(16).padStart(2, '0')).join('');
}

function hexToBuf(hex: string): Uint8Array {
  const bytes = new Uint8Array(hex.length / 2);
  for (let i = 0; i < hex.length; i += 2) {
    bytes[i / 2] = parseInt(hex.substring(i, i + 2), 16);
  }
  return bytes;
}

export async function hashPassword(password: string): Promise<{ hash: string; salt: string }> {
  const salt = crypto.getRandomValues(new Uint8Array(16));
  const hash = await pbkdf2(password, salt);
  return { hash: bufToHex(hash), salt: bufToHex(salt.buffer as ArrayBuffer) };
}

export async function verifyPassword(password: string, hash: string, salt: string): Promise<boolean> {
  const derived = await pbkdf2(password, hexToBuf(salt));
  return bufToHex(derived) === hash;
}

async function pbkdf2(password: string, salt: Uint8Array): Promise<ArrayBuffer> {
  const keyMaterial = await crypto.subtle.importKey(
    'raw',
    new TextEncoder().encode(password),
    'PBKDF2',
    false,
    ['deriveBits'],
  );
  return crypto.subtle.deriveBits(
    { name: 'PBKDF2', salt, iterations: 100_000, hash: 'SHA-256' },
    keyMaterial,
    256,
  );
}

// ---------------------------------------------------------------------------
// App session JWTs — issued at login, sent as `Authorization: Bearer <jwt>`
// on every subsequent request.
// ---------------------------------------------------------------------------

export async function signAppToken(userId: number, secret: string): Promise<string> {
  const key = new TextEncoder().encode(secret);
  return new SignJWT({ uid: userId })
    .setProtectedHeader({ alg: 'HS256' })
    .setIssuedAt()
    .setExpirationTime('180d')
    .sign(key);
}

export async function verifyAppToken(token: string, secret: string): Promise<number | null> {
  try {
    const key = new TextEncoder().encode(secret);
    const { payload } = await jwtVerify(token, key);
    const uid = payload.uid;
    return typeof uid === 'number' ? uid : null;
  } catch {
    return null;
  }
}

// ---------------------------------------------------------------------------
// Google ID token verification — cryptographically checks the token against
// Google's public keys, so we never trust client-supplied identity fields.
// ---------------------------------------------------------------------------

export type GoogleProfile = {
  sub: string;
  email: string;
  name: string;
  picture: string;
};

export async function verifyGoogleIdToken(idToken: string, env: Bindings): Promise<GoogleProfile> {
  const { payload } = await jwtVerify(idToken, GOOGLE_JWKS, {
    issuer: ['https://accounts.google.com', 'accounts.google.com'],
    audience: env.GOOGLE_WEB_CLIENT_ID || undefined,
  });

  if (!payload.sub || !payload.email) {
    throw new Error('Google token missing sub/email');
  }

  return {
    sub: String(payload.sub),
    email: String(payload.email),
    name: (payload.name as string) || '',
    picture: (payload.picture as string) || '',
  };
}

// Handy for local debugging only — NOT used for verification.
export function unsafeDecodeGoogleToken(idToken: string) {
  return decodeJwt(idToken);
}
