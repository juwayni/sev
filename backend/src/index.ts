import { Hono } from 'hono';
import { cors } from 'hono/cors';
import type { AppEnv } from './types';
import { verifyAppToken } from './auth';

import authRoutes from './routes/auth';
import userRoutes from './routes/users';
import likeRoutes from './routes/likes';
import conversationRoutes from './routes/conversations';
import storyRoutes from './routes/stories';
import mediaRoutes from './routes/media';

export { ChatHub } from './durable_objects/chat_hub';

const app = new Hono<AppEnv>();

app.use('*', cors({ origin: '*', allowMethods: ['GET', 'POST', 'PUT', 'DELETE'] }));

// Routes that don't require a signed-in user.
const publicPaths = new Set(['/user/login', '/user/create', '/app', '/interests', '/desireds']);

app.use('*', async (c, next) => {
  // /media/* is served publicly (it's already unguessable UUID-keyed
  // objects; add your own auth here if you need private media).
  if (c.req.path.startsWith('/media/') || c.req.path === '/ws') {
    return next();
  }
  if (publicPaths.has(c.req.path)) {
    return next();
  }

  const authHeader = c.req.header('Authorization') || '';
  const token = authHeader.startsWith('Bearer ') ? authHeader.slice(7) : '';
  const userId = token ? await verifyAppToken(token, c.env.JWT_SECRET) : null;

  if (userId == null) {
    return c.json({ success: false, message: 'Yetkisiz erişim' }, 401);
  }

  c.set('userId', userId);
  await next();
});

// WebSocket upgrade — forwarded straight to the ChatHub Durable Object,
// which does its own token check (?token=... query param, since browsers/
// Dart's web_socket_channel can't set custom headers on the handshake).
app.get('/ws', async (c) => {
  const id = c.env.CHAT_HUB.idFromName('global');
  const stub = c.env.CHAT_HUB.get(id);
  return stub.fetch(c.req.raw);
});

app.route('/', authRoutes);
app.route('/', userRoutes);
app.route('/', likeRoutes);
app.route('/', conversationRoutes);
app.route('/', storyRoutes);
app.route('/media', mediaRoutes);

app.notFound((c) => c.json({ success: false, message: 'Not found' }, 404));

app.onError((err, c) => {
  console.error(err);
  return c.json({ success: false, message: 'Sunucu hatası' }, 500);
});

export default app;
