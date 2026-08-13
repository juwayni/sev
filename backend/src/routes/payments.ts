import { Hono } from 'hono';
import type { AppEnv } from '../types';
import { createStarsInvoiceLink } from '../services/payments';

const payments = new Hono<AppEnv>();

/**
 * POST /payments/stars/invoice
 * Body: { type: 'premium' | 'credits', plan: string (e.g. '1m', '100'), stars: number }
 * Generates and returns a Telegram Stars invoice link.
 */
payments.post('/payments/stars/invoice', async (c) => {
  const userId = c.get('userId');
  const body = await c.req.json<{ type?: 'premium' | 'credits'; plan?: string; pack?: string; stars?: number }>();

  const type = body.type;
  const planOrPack = body.type === 'premium' ? body.plan : body.pack;
  const stars = body.stars;

  if (!type || !planOrPack || !stars) {
    return c.json({ success: false, message: 'Missing payment parameters' }, 400);
  }

  const invoiceLink = await createStarsInvoiceLink(c.env, {
    userId,
    type,
    planOrPack,
    stars,
  });

  if (!invoiceLink) {
    return c.json({ success: false, message: 'Failed to create Stars invoice' }, 500);
  }

  return c.json({
    success: true,
    invoice_link: invoiceLink,
  });
});

export default payments;
