import { Hono } from 'hono';
import type { AppEnv } from '../types';

const media = new Hono<AppEnv>();

/**
 * GET /:key+ — serves an object from R2, cached at Cloudflare's edge.
 *
 * This is what PUBLIC_MEDIA_BASE_URL points at. Using the Cache API here
 * means repeat requests for the same avatar/story/chat image are served
 * straight from Cloudflare's edge cache (fast, and R2 itself is never
 * re-read), which is what keeps this free at real traffic — R2 already has
 * zero egress fees, and this avoids even the R2 read operation on cache
 * hits.
 *
 * For even better performance/cost at scale, you can skip this route
 * entirely and point a custom domain directly at the R2 bucket via
 * "R2 > bucket > Settings > Custom Domains" — Cloudflare then serves and
 * caches it automatically with no Worker invocation at all. This route is
 * the zero-extra-setup alternative that works immediately after deploy.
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
