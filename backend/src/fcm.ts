import { SignJWT, importPKCS8 } from 'jose';
import type { Bindings } from './types';

// Module-level cache: an isolate typically serves many requests before
// being recycled, so caching the OAuth2 access token (valid ~1hr) avoids
// re-signing a JWT and round-tripping to Google on every single push.
// Safe to lose on recycle — it just re-fetches.
let cachedToken: { accessToken: string; expiresAt: number } | null = null;

/**
 * Exchanges the Firebase service account's credentials for a short-lived
 * OAuth2 access token, via the standard JWT Bearer flow (RS256-signed JWT
 * -> POST to Google's token endpoint). This is what authenticates calls to
 * the FCM v1 HTTP API — no legacy server key needed.
 */
async function getAccessToken(env: Bindings): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  if (cachedToken && cachedToken.expiresAt - 60 > now) {
    return cachedToken.accessToken;
  }

  const privateKeyPem = env.FCM_PRIVATE_KEY.replace(/\\n/g, '\n');
  const key = await importPKCS8(privateKeyPem, 'RS256');

  const jwt = await new SignJWT({
    scope: 'https://www.googleapis.com/auth/firebase.messaging',
  })
    .setProtectedHeader({ alg: 'RS256' })
    .setIssuer(env.FCM_CLIENT_EMAIL)
    .setSubject(env.FCM_CLIENT_EMAIL)
    .setAudience('https://oauth2.googleapis.com/token')
    .setIssuedAt(now)
    .setExpirationTime(now + 3600)
    .sign(key);

  const res = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion: jwt,
    }),
  });

  if (!res.ok) {
    throw new Error(`FCM token exchange failed: ${res.status} ${await res.text()}`);
  }

  const data = await res.json<{ access_token: string; expires_in: number }>();
  cachedToken = { accessToken: data.access_token, expiresAt: now + data.expires_in };
  return data.access_token;
}

export type PushPayload = {
  title: string;
  body: string;
  data?: Record<string, string>;
};

/**
 * Sends a push notification to a single device token via FCM's v1 HTTP
 * API. Best-effort: failures (bad/expired token, missing config, etc.) are
 * caught and logged rather than thrown, since a failed push should never
 * break the message-send request that triggered it.
 */
export async function sendPushNotification(env: Bindings, deviceToken: string, payload: PushPayload): Promise<void> {
  if (!env.FCM_PROJECT_ID || !env.FCM_CLIENT_EMAIL || !env.FCM_PRIVATE_KEY) {
    // Not configured — silently skip. See backend/README.md "Push
    // notifications" for setup steps.
    return;
  }

  try {
    const accessToken = await getAccessToken(env);

    const res = await fetch(`https://fcm.googleapis.com/v1/projects/${env.FCM_PROJECT_ID}/messages:send`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${accessToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        message: {
          token: deviceToken,
          notification: { title: payload.title, body: payload.body },
          data: payload.data ?? {},
          android: { priority: 'high' },
          apns: { headers: { 'apns-priority': '10' } },
        },
      }),
    });

    if (!res.ok) {
      const errText = await res.text();
      console.error(`[FCM] Push failed (${res.status}): ${errText}`);
    }
  } catch (e) {
    console.error('[FCM] Push error:', e);
  }
}

/** Sends the same push to every token in [deviceTokens], in parallel. */
export async function sendPushToDevices(env: Bindings, deviceTokens: string[], payload: PushPayload): Promise<void> {
  await Promise.all(deviceTokens.map((token) => sendPushNotification(env, token, payload)));
}
