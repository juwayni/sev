import { Hono } from 'hono';
import type { AppEnv } from '../types';
import { handleSuccessfulStarsPayment } from '../services/payments';
import { sendTelegramBotMessage } from '../services/telegram';

const telegram = new Hono<AppEnv>();

/**
 * POST /telegram/webhook
 * Handles incoming Telegram Bot Webhook updates (pre-checkout query, successful payment).
 */
telegram.post('/telegram/webhook', async (c) => {
  const update = await c.req.json<any>();
  const db = c.env.DB;
  const botToken = c.env.TELEGRAM_BOT_TOKEN;

  if (!botToken) {
    return c.json({ ok: false, error: 'TELEGRAM_BOT_TOKEN is not configured' }, 500);
  }

  // 1. Handle pre_checkout_query
  if (update.pre_checkout_query) {
    const preCheckoutId = update.pre_checkout_query.id;
    const url = `https://api.telegram.org/bot${botToken}/answerPreCheckoutQuery`;

    try {
      const res = await fetch(url, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          pre_checkout_query_id: preCheckoutId,
          ok: true,
        }),
      });
      if (res.ok) {
        return c.json({ ok: true });
      } else {
        console.error('Failed to answer pre-checkout query:', await res.text());
        return c.json({ ok: false }, 500);
      }
    } catch (e) {
      console.error('Error answering pre-checkout query:', e);
      return c.json({ ok: false }, 500);
    }
  }

  // 2. Handle successful_payment
  const message = update.message;
  if (message && message.successful_payment) {
    const payment = message.successful_payment;
    const payload = payment.invoice_payload; // userId:type:planOrPack
    const totalAmount = payment.total_amount; // amount in Stars
    const telegramPaymentChargeId = payment.telegram_payment_charge_id;

    try {
      const parts = payload.split(':');
      if (parts.length === 3) {
        const userId = parseInt(parts[0], 10);
        const type = parts[1] as 'premium' | 'credits';
        const planOrPack = parts[2];

        const ok = await handleSuccessfulStarsPayment(
          db,
          userId,
          type,
          planOrPack,
          totalAmount,
          telegramPaymentChargeId
        );

        if (ok) {
          // Send a message to confirm the purchase to the user
          const text =
            type === 'premium'
              ? `🎉 <b>Thank you!</b> Your Premium membership is now active. Enjoy unlimited swipes, visits, and special highlights!`
              : `🎉 <b>Thank you!</b> Your account has been credited with <b>${planOrPack} credits</b>. Let's start uploading stories!`;

          await sendTelegramBotMessage(botToken, message.chat.id, text);
        }
      }
    } catch (e) {
      console.error('Error processing successful payment webhook:', e);
    }

    return c.json({ ok: true });
  }

  return c.json({ ok: true });
});

export default telegram;
