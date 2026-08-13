export interface TelegramUser {
  id: number;
  first_name: string;
  last_name?: string;
  username?: string;
  language_code?: string;
  is_premium?: boolean;
}

/**
 * Validates Telegram Mini App initData cryptographically using Web Crypto API.
 * Returns the parsed user object if valid, otherwise null.
 */
export async function validateTelegramInitData(initData: string, botToken: string): Promise<TelegramUser | null> {
  if (!initData || !botToken) return null;

  try {
    const params = new URLSearchParams(initData);
    const hash = params.get('hash');
    if (!hash) return null;

    // Remove hash parameter for validation
    params.delete('hash');

    // Sort parameters alphabetically
    const sortedKeys = Array.from(params.keys()).sort();
    const dataCheckString = sortedKeys
      .map((key) => `${key}=${params.get(key)}`)
      .join('\n');

    const encoder = new TextEncoder();

    // 1. Compute HMAC-SHA256 of botToken using constant key "WebAppData"
    const webAppDataKeyMaterial = await crypto.subtle.importKey(
      'raw',
      encoder.encode('WebAppData'),
      { name: 'HMAC', hash: 'SHA-256' },
      false,
      ['sign']
    );
    const secretKeyBuffer = await crypto.subtle.sign(
      'HMAC',
      webAppDataKeyMaterial,
      encoder.encode(botToken)
    );

    // 2. Compute HMAC-SHA256 of dataCheckString using secretKeyBuffer
    const finalKeyMaterial = await crypto.subtle.importKey(
      'raw',
      secretKeyBuffer,
      { name: 'HMAC', hash: 'SHA-256' },
      false,
      ['sign']
    );
    const signatureBuffer = await crypto.subtle.sign(
      'HMAC',
      finalKeyMaterial,
      encoder.encode(dataCheckString)
    );

    // 3. Convert signature to hex
    const computedHash = Array.from(new Uint8Array(signatureBuffer))
      .map((b) => b.toString(16).padStart(2, '0'))
      .join('');

    // 4. Compare hex signature
    if (computedHash !== hash) {
      console.warn('Telegram initData verification hash mismatch');
      return null;
    }

    // 5. Verify auth_date freshness (e.g. 24 hours validity)
    const authDate = parseInt(params.get('auth_date') || '0', 10);
    const now = Math.floor(Date.now() / 1000);
    if (now - authDate > 86400) {
      console.warn('Telegram initData is expired (older than 24 hours)');
      return null;
    }

    // 6. Parse and return the user object
    const userStr = params.get('user');
    if (!userStr) return null;

    return JSON.parse(userStr) as TelegramUser;
  } catch (e) {
    console.error('Error validating Telegram initData:', e);
    return null;
  }
}

/**
 * Sends a notification using Telegram Bot API.
 */
export async function sendTelegramBotMessage(botToken: string, chatId: string, text: string): Promise<boolean> {
  if (!botToken || !chatId) return false;
  try {
    const url = `https://api.telegram.org/bot${botToken}/sendMessage`;
    const res = await fetch(url, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        chat_id: chatId,
        text: text,
        parse_mode: 'HTML',
      }),
    });
    return res.ok;
  } catch (e) {
    console.error('Failed to send Telegram message:', e);
    return false;
  }
}
