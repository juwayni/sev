-- Sevgilim Telegram Media, Subscriptions, and Immutable Credit Ledger migrations

-- User Photos table
CREATE TABLE IF NOT EXISTS user_photos (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  telegram_file_id TEXT NOT NULL,
  media_type TEXT NOT NULL DEFAULT 'image', -- 'image' | 'video'
  sort_order INTEGER NOT NULL DEFAULT 0,
  created_at TEXT NOT NULL DEFAULT (datetime('now'))
);
CREATE INDEX IF NOT EXISTS idx_user_photos_user ON user_photos(user_id);

-- Subscriptions table
CREATE TABLE IF NOT EXISTS subscriptions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  product_id TEXT NOT NULL,          -- e.g. 'premium_1m', 'premium_3m', 'premium_6m'
  payment_id TEXT NOT NULL UNIQUE,     -- charge/invoice ID to avoid duplicate grants
  started_at TEXT NOT NULL DEFAULT (datetime('now')),
  expires_at TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'active' -- 'active' | 'expired' | 'cancelled'
);
CREATE INDEX IF NOT EXISTS idx_subscriptions_user ON subscriptions(user_id);

-- Immutable Credit Ledger
CREATE TABLE IF NOT EXISTS credit_transactions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  amount INTEGER NOT NULL,            -- e.g., +100 or -20
  type TEXT NOT NULL,                 -- 'purchase' | 'gift' | 'promotion' | 'refund' | 'premium' | 'adjustment'
  reference_type TEXT NOT NULL,       -- 'stars_payment' | 'gift_send' | 'story_post' | 'sign_up' | 'admin'
  reference_id TEXT UNIQUE,           -- Unique identifier to prevent duplicate actions/double-spent
  balance_after INTEGER NOT NULL,
  created_at TEXT NOT NULL DEFAULT (datetime('now'))
);
CREATE INDEX IF NOT EXISTS idx_credit_transactions_user ON credit_transactions(user_id);

-- User Gifts table
CREATE TABLE IF NOT EXISTS user_gifts (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  from_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  to_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  gift_id TEXT NOT NULL,
  created_at TEXT NOT NULL DEFAULT (datetime('now'))
);
CREATE INDEX IF NOT EXISTS idx_user_gifts_to ON user_gifts(to_id);
CREATE INDEX IF NOT EXISTS idx_user_gifts_from ON user_gifts(from_id);
