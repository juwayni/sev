export type Bindings = {
  DB: D1Database;
  MEDIA_BUCKET: R2Bucket;
  CHAT_HUB?: DurableObjectNamespace;
  JWT_SECRET: string;
  TELEGRAM_BOT_TOKEN: string; // The token for Telegram Bot API verification & native notifications
  PUBLIC_MEDIA_BASE_URL: string;
  // Firebase or obsolete fields made optional
  GOOGLE_WEB_CLIENT_ID?: string;
  FCM_PROJECT_ID?: string;
  FCM_CLIENT_EMAIL?: string;
  FCM_PRIVATE_KEY?: string;
};

export type Variables = {
  userId: number;
};

export type AppEnv = {
  Bindings: Bindings;
  Variables: Variables;
};

// Credit costs for paid features
export const COSTS = {
  message: 2,
  image_show: 25,
  image_send: 50,
  video_show: 20,
  video_send: 40,
  voice_send: 20,
  story: 20,
};

// Gift catalog — price is server-side source of truth
export const GIFTS: Record<string, { name: string; price: number }> = {
  'gift-1': { name: 'Kiss', price: 40 },
  'gift-2': { name: 'Rose', price: 100 },
  'gift-3': { name: 'Heart', price: 200 },
  'gift-4': { name: 'Wine', price: 500 },
  'gift-5': { name: 'Lipstick', price: 1000 },
  'gift-6': { name: 'Diamond', price: 2000 },
};
