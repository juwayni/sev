import { sendTelegramBotMessage } from './telegram';
import type { Bindings } from '../types';

/**
 * Sends a notification of a new like received.
 */
export async function notifyNewLike(
  env: Bindings,
  targetTelegramId: string,
  likerName: string
): Promise<boolean> {
  const botToken = env.TELEGRAM_BOT_TOKEN;
  if (!botToken || !targetTelegramId) return false;

  const text = `💗 <b>${likerName}</b> liked your profile!\n\nOpen the app to see who liked you and swipe back!`;
  return sendTelegramBotMessage(botToken, targetTelegramId, text);
}

/**
 * Sends a notification of a mutual match.
 */
export async function notifyMutualMatch(
  env: Bindings,
  userATelegramId: string,
  userBTelegramId: string,
  userAName: string,
  userBName: string,
  userAUsername?: string,
  userBUsername?: string
): Promise<void> {
  const botToken = env.TELEGRAM_BOT_TOKEN;
  if (!botToken) return;

  // Notification for User A
  const textA = `🎉 <b>It's a Match!</b>\n\nYou and <b>${userBName}</b> liked each other.\n\n${
    userBUsername ? `Message them directly: @${userBUsername}` : `Open the app to start chatting!`
  }`;
  if (userATelegramId) {
    await sendTelegramBotMessage(botToken, userATelegramId, textA);
  }

  // Notification for User B
  const textB = `🎉 <b>It's a Match!</b>\n\nYou and <b>${userAName}</b> liked each other.\n\n${
    userAUsername ? `Message them directly: @${userAUsername}` : `Open the app to start chatting!`
  }`;
  if (userBTelegramId) {
    await sendTelegramBotMessage(botToken, userBTelegramId, textB);
  }
}
