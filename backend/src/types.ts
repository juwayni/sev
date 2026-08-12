export type Bindings = {
  DB: D1Database;
  MEDIA_BUCKET: R2Bucket;
  CHAT_HUB: DurableObjectNamespace;
  JWT_SECRET: string;
  GOOGLE_WEB_CLIENT_ID: string;
  PUBLIC_MEDIA_BASE_URL: string;
  // Firebase service account, for sending push notifications via FCM's v1
  // HTTP API (see backend/README.md "Push notifications"). Optional — if
  // unset, push sending is silently skipped (in-app/socket delivery still
  // works fine without it).
  FCM_PROJECT_ID: string;
  FCM_CLIENT_EMAIL: string;
  FCM_PRIVATE_KEY: string;
};

export type Variables = {
  userId: number;
};

export type AppEnv = {
  Bindings: Bindings;
  Variables: Variables;
};

// Credit costs — mirrors UtilProvider's defaults in the Flutter app
// (GET /app returns these so the client can override them without a
// redeploy). Keep both in sync if you change pricing.
export const COSTS = {
  message: 2,
  image_show: 25,
  image_send: 50,
  video_show: 20,
  video_send: 40,
  voice_send: 20,
  story: 20,
};

// Gift catalog — MUST mirror lib/utils/gifts.dart exactly. The backend is
// the source of truth for price (never trust a client-supplied price).
export const GIFTS: Record<string, { name: string; price: number }> = {
  'gift-1': { name: 'Öpücük', price: 40 },
  'gift-2': { name: 'Gül', price: 100 },
  'gift-3': { name: 'Kalp', price: 200 },
  'gift-4': { name: 'Şarap', price: 500 },
  'gift-5': { name: 'Ruj', price: 1000 },
  'gift-6': { name: 'Pırlanta', price: 2000 },
};
