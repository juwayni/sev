import { Hono } from 'hono';
import type { AppEnv } from '../types';
import { getTelegramFilePath } from '../services/telegram';

const media = new Hono<AppEnv>();

/**
 * GET /media/telegram/:file_id — serves objects proxied from Telegram Bot API securely and caches them.
 */
media.get('/telegram/:file_id', async (c) => {
  const fileId = c.req.param('file_id');
  const botToken = c.env.TELEGRAM_BOT_TOKEN;

  if (!fileId || !botToken || botToken === 'YOUR_TELEGRAM_BOT_TOKEN' || botToken === 'YOUR_BOT_TOKEN') {
    // Return a generic blurred fallback image during dev/mock fallback
    return c.redirect('https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&q=80&w=250&blur=80');
  }

  const cache = caches.default;
  const cacheKey = new Request(c.req.url, c.req.raw);
  const cachedResponse = await cache.match(cacheKey);
  if (cachedResponse) return cachedResponse;

  try {
    // 1. Get file path
    const filePath = await getTelegramFilePath(botToken, fileId);
    if (!filePath) return c.notFound();

    // 2. Fetch from Telegram
    const telegramFileUrl = `https://api.telegram.org/file/bot${botToken}/${filePath}`;
    const res = await fetch(telegramFileUrl);
    if (!res.ok) return c.notFound();

    const headers = new Headers();
    const contentType = res.headers.get('Content-Type') || 'image/jpeg';
    headers.set('Content-Type', contentType);
    headers.set('Cache-Control', 'public, max-age=31536000, immutable'); // Cache for 1 year since file_id is immutable

    const response = new Response(res.body, { headers });
    c.executionCtx.waitUntil(cache.put(cacheKey, response.clone()));
    return response;
  } catch (e) {
    console.error('Error proxying Telegram media:', e);
    return c.json({ success: false, message: 'Failed to proxy media' }, 500);
  }
});

/**
 * GET /:key+ — serves an object from R2, cached at Cloudflare's edge.
 */
media.get('/*', async (c) => {
  const key = c.req.param('*');
  if (!key) return c.notFound();

  const cache = caches.default;
  const cacheKey = new Request(c.req.url, c.req.raw);

  const cached = await cache.match(cacheKey);
  if (cached) return cached;

  const object = await c.env.MEDIA_BUCKET.get(key);
  if (!object) return c.notFound();

  const headers = new Headers();
  object.writeHttpMetadata(headers);
  headers.set('etag', object.httpEtag);
  headers.set('Cache-Control', 'public, max-age=604800, immutable'); // 7 days

  const response = new Response(object.body, { headers });
  c.executionCtx.waitUntil(cache.put(cacheKey, response.clone()));
  return response;
});

export default media;
