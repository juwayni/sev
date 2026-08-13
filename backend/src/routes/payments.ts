import { Hono } from 'hono';
import type { AppEnv } from '../types';
import { createStarsInvoiceLink } from '../services/payments';

const payments = new Hono<AppEnv>();

// Authoritative lists of products and their prices in Stars
const CREDIT_PRODUCTS = [
  { pack: '100', stars: 50, label: '100 Credits' },
  { pack: '500', stars: 200, label: '500 Credits' },
  { pack: '1000', stars: 350, label: '1000 Credits' },
  { pack: '5000', stars: 1500, label: '5000 Credits' },
];

const PREMIUM_PRODUCTS = [
  { plan: '1m', stars: 250, label: '1 Month Premium' },
  { plan: '3m', stars: 600, label: '3 Months Premium' },
  { plan: '6m', stars: 1000, label: '6 Months Premium' },
];

/**
 * GET /payments/products
 * Returns authoritative backend packages & plans with pricing in Stars.
 */
payments.get('/payments/products', (c) => {
  return c.json({
    success: true,
    credits: CREDIT_PRODUCTS,
    premium: PREMIUM_PRODUCTS,
  });
});

/**
 * POST /payments/stars/invoice
 * Body: { type: 'premium' | 'credits', plan: string }
 * Generates a real Telegram Stars invoice link. Prices are calculated backend-authoritatively.
 */
payments.post('/payments/stars/invoice', async (c) => {
  const userId = c.get('userId');
  const body = await c.req.json<{ type?: 'premium' | 'credits'; plan?: string; pack?: string }>();

  const type = body.type;
  const planOrPack = type === 'premium' ? body.plan : body.pack;

  if (!type || !planOrPack) {
    return c.json({ success: false, message: 'Missing payment parameters' }, 400);
  }

  // Determine Stars price backend-authoritatively
  let stars = 0;
  if (type === 'premium') {
    const prod = PREMIUM_PRODUCTS.find((p) => p.plan === planOrPack);
    if (!prod) return c.json({ success: false, message: 'Invalid Premium plan' }, 400);
    stars = prod.stars;
  } else {
    const prod = CREDIT_PRODUCTS.find((p) => p.pack === planOrPack);
    if (!prod) return c.json({ success: false, message: 'Invalid Credits package' }, 400);
    stars = prod.stars;
  }

  const invoiceLink = await createStarsInvoiceLink(c.env, {
    userId,
    type,
    planOrPack,
    stars,
  });

  if (!invoiceLink) {
    return c.json({ success: false, message: 'Failed to create Stars invoice link' }, 500);
  }

  return c.json({
    success: true,
    invoice_link: invoiceLink,
  });
});

export default payments;
