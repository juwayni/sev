-- Sevgilim Telegram Mini App migration schema
-- Apply with: wrangler d1 migrations apply sevgilim-db --local|--remote

-- Add Telegram columns to users table (without UNIQUE constraint directly in ALTER TABLE)
ALTER TABLE users ADD COLUMN telegram_id TEXT;
ALTER TABLE users ADD COLUMN username TEXT;
ALTER TABLE users ADD COLUMN first_name TEXT;
ALTER TABLE users ADD COLUMN last_name TEXT;
ALTER TABLE users ADD COLUMN language_code TEXT;

-- Create unique index for telegram_id
CREATE UNIQUE INDEX IF NOT EXISTS idx_users_telegram_id ON users(telegram_id);

-- Drop deprecated tables to clean up messaging and FCM devices
DROP TABLE IF EXISTS messages;
DROP TABLE IF EXISTS conversations;
DROP TABLE IF EXISTS devices;

-- Create payments table to track Telegram Stars orders
CREATE TABLE IF NOT EXISTS payments (
  id TEXT PRIMARY KEY,
  user_id INTEGER NOT NULL REFERENCES users(id),
  type TEXT NOT NULL,         -- 'premium' | 'credits'
  amount INTEGER NOT NULL,     -- amount in Telegram Stars
  status TEXT NOT NULL DEFAULT 'pending', -- 'pending' | 'completed' | 'failed'
  payload TEXT,
  created_at TEXT NOT NULL DEFAULT (datetime('now'))
);
CREATE INDEX IF NOT EXISTS idx_payments_user ON payments(user_id);
