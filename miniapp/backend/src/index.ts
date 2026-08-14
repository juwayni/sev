import { Hono } from 'hono';
import { cors } from 'hono/cors';
import type { AppEnv } from './types';
import { verifyAppToken } from './auth';

// Route imports
import authRoutes from './routes/auth';
import discoverRoutes from './routes/discover';
import userRoutes from './routes/users';
import likeRoutes from './routes/likes';
import conversationRoutes from './routes/conversations';
import storyRoutes from './routes/stories';
import mediaRoutes from './routes/media';
import paymentRoutes from './routes/payments';
import telegramRoutes from './routes/telegram';

const app = new Hono<AppEnv>();

app.use('*', cors({ origin: '*', allowMethods: ['GET', 'POST', 'PUT', 'DELETE'] }));

// Routes that don't require signed-in JWT authorization
const publicPaths = new Set([
  '/user/login',
  '/user/create',
  '/app',
  '/interests',
  '/desireds',
  '/telegram/webhook'
]);

import { validateTelegramInitData } from './services/telegram';
import { type UserRow } from './db';

app.use('*', async (c, next) => {
  // /media/* is served publicly (UUID-keyed static files)
  if (c.req.path.startsWith('/media/')) {
    return next();
  }
  if (publicPaths.has(c.req.path)) {
    return next();
  }

  const authHeader = c.req.header('Authorization') || '';
  const token = authHeader.startsWith('Bearer ') ? authHeader.slice(7) : '';
  let userId = token ? await verifyAppToken(token, c.env.JWT_SECRET) : null;

  // Fallback to X-Telegram-Init-Data cryptographic verification
  if (userId == null) {
    const initData = c.req.header('X-Telegram-Init-Data') || '';
    const botToken = c.env.TELEGRAM_BOT_TOKEN;
    if (initData && botToken && botToken !== 'YOUR_TELEGRAM_BOT_TOKEN' && botToken !== 'YOUR_BOT_TOKEN') {
      const tgUser = await validateTelegramInitData(initData, botToken);
      if (tgUser) {
        const user = await c.env.DB
          .prepare('SELECT id FROM users WHERE telegram_id = ?')
          .bind(String(tgUser.id))
          .first<{ id: number }>();
        if (user) {
          userId = user.id;
        }
      }
    }
  }

  if (userId == null) {
    return c.json({ success: false, message: 'Unauthorized access' }, 401);
  }

  c.set('userId', userId);
  await next();
});

// Route registration
app.route('/', authRoutes);
app.route('/', discoverRoutes);
app.route('/', userRoutes);
app.route('/', likeRoutes);
app.route('/', conversationRoutes);
app.route('/', storyRoutes);
app.route('/media', mediaRoutes);
app.route('/', paymentRoutes);
app.route('/', telegramRoutes);

app.notFound((c) => c.json({ success: false, message: 'Not found' }, 404));

app.onError((err, c) => {
  console.error(err);
  return c.json({ success: false, message: 'Internal server error' }, 500);
});

export default app;
