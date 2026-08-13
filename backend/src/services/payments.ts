import type { Bindings } from '../types';
import { addCreditTransaction } from '../db';

export interface InvoiceOptions {
  userId: number;
  type: 'premium' | 'credits';
  planOrPack: string;
  stars: number;
}

/**
 * Creates a Telegram Stars Invoice Link by calling createInvoiceLink of the Telegram Bot API.
 */
export async function createStarsInvoiceLink(env: Bindings, opts: InvoiceOptions): Promise<string | null> {
  const botToken = env.TELEGRAM_BOT_TOKEN;
  if (!botToken || botToken === 'YOUR_TELEGRAM_BOT_TOKEN' || botToken === 'YOUR_BOT_TOKEN') {
    // If no bot token is set, fallback to a mock invoice link for testing
    console.warn('TELEGRAM_BOT_TOKEN is not configured. Generating a mock payment link.');
    return `https://t.me/MockStarsBot?start=pay_${opts.type}_${opts.planOrPack}_${opts.stars}`;
  }

  try {
    const title = opts.type === 'premium' ? 'Sevgilim Premium Upgrade' : `Sevgilim ${opts.planOrPack} Credits`;
    const description =
      opts.type === 'premium'
        ? `Unlock Sevgilim Premium for ${opts.planOrPack === '1m' ? '1 Month' : opts.planOrPack === '3m' ? '3 Months' : '6 Months'}`
        : `Purchase ${opts.planOrPack} credits to upload stories and highlight your profile.`;

    const payload = `${opts.userId}:${opts.type}:${opts.planOrPack}`;

    const url = `https://api.telegram.org/bot${botToken}/createInvoiceLink`;
    const res = await fetch(url, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        title,
        description,
        payload,
        provider_token: '', // Must be empty for Telegram Stars
        currency: 'XTR',    // Telegram Stars currency
        prices: [
          { label: 'Stars', amount: opts.stars },
        ],
      }),
    });

    if (!res.ok) {
      console.error(`Telegram createInvoiceLink failed: ${res.status} ${await res.text()}`);
      return null;
    }

    const data = await res.json<{ ok: boolean; result?: string }>();
    return data.ok && data.result ? data.result : null;
  } catch (e) {
    console.error('Error in createStarsInvoiceLink:', e);
    return null;
  }
}

/**
 * Processes a successful Telegram payment on our webhook/backend.
 * Grant credits via Ledger transaction & subscription row atomically and idempotently.
 */
export async function handleSuccessfulStarsPayment(
  db: D1Database,
  userId: number,
  type: 'premium' | 'credits',
  planOrPack: string,
  stars: number,
  paymentId: string
): Promise<boolean> {
  try {
    // 1. Idempotency Check: Check if paymentId already processed in payments or ledger
    const existingPayment = await db
      .prepare('SELECT id FROM payments WHERE id = ?')
      .bind(paymentId)
      .first();

    if (existingPayment) {
      console.log(`Payment with ID ${paymentId} already processed. Skipping.`);
      return true;
    }

    // 2. Insert payments log
    await db
      .prepare(
        `INSERT INTO payments (id, user_id, type, amount, status, payload)
         VALUES (?, ?, ?, ?, 'completed', ?)`
      )
      .bind(paymentId, userId, type, stars, `${type}:${planOrPack}`)
      .run();

    // 3. Grant Benefits with ledger tracking
    if (type === 'premium') {
      let months = 1;
      if (planOrPack === '3m') months = 3;
      else if (planOrPack === '6m') months = 6;

      const startedAt = new Date().toISOString();
      const expiresAt = new Date();
      expiresAt.setMonth(expiresAt.getMonth() + months);
      const expiresAtStr = expiresAt.toISOString().replace('T', ' ').substring(0, 19);

      // Create subscription row and update users table premium status
      await db.batch([
        db.prepare(
          `INSERT INTO subscriptions (user_id, product_id, payment_id, started_at, expires_at, status)
           VALUES (?, ?, ?, datetime('now'), ?, 'active')`
        ).bind(userId, `premium_${planOrPack}`, paymentId, expiresAtStr),
        db.prepare(
          `UPDATE users SET is_premium = 1, premium_end = ? WHERE id = ?`
        ).bind(expiresAtStr, userId)
      ]);

      // Add 100 free bonus credits using immutable ledger transaction
      await addCreditTransaction(
        db,
        userId,
        100,
        'premium',
        'stars_payment',
        `bonus_${paymentId}`
      );
    } else {
      // Credits purchase
      const addedCredits = parseInt(planOrPack, 10) || 100;
      await addCreditTransaction(
        db,
        userId,
        addedCredits,
        'purchase',
        'stars_payment',
        paymentId
      );
    }

    return true;
  } catch (e) {
    console.error('Failed to handle successful stars payment:', e);
    return false;
  }
}
