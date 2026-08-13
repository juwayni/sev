import type { Bindings } from '../types';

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
    // 1. Insert payment record
    await db
      .prepare(
        `INSERT INTO payments (id, user_id, type, amount, status, payload)
         VALUES (?, ?, ?, ?, 'completed', ?)`
      )
      .bind(paymentId, userId, type, stars, `${type}:${planOrPack}`)
      .run();

    // 2. Grant benefit
    if (type === 'premium') {
      let months = 1;
      if (planOrPack === '3m') months = 3;
      else if (planOrPack === '6m') months = 6;

      await db
        .prepare(
          `UPDATE users SET
             is_premium = 1,
             premium_end = datetime('now', ?),
             credit = credit + 100 -- bonus credits
           WHERE id = ?`
        )
        .bind(`+${months} months`, userId)
        .run();
    } else {
      const addedCredits = parseInt(planOrPack, 10) || 100;
      await db
        .prepare('UPDATE users SET credit = credit + ? WHERE id = ?')
        .bind(addedCredits, userId)
        .run();
    }

    return true;
  } catch (e) {
    console.error('Failed to handle successful stars payment:', e);
    return false;
  }
}
