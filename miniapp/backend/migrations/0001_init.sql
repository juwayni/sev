-- Sevgilim app — initial schema
-- Apply with: wrangler d1 migrations apply sevgilim-db --local|--remote

CREATE TABLE users (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  email TEXT UNIQUE,
  google_id TEXT UNIQUE,
  password_hash TEXT,
  password_salt TEXT,
  name TEXT NOT NULL DEFAULT '',
  telephone TEXT DEFAULT '',
  gender INTEGER NOT NULL DEFAULT 0,       -- 0=male,1=female (matches app convention)
  like_gender INTEGER NOT NULL DEFAULT 0,  -- gender preference
  birth_date TEXT,
  about TEXT DEFAULT '',
  avatar TEXT DEFAULT '',
  city TEXT DEFAULT '',
  country TEXT DEFAULT '',
  lat REAL,
  long REAL,
  credit INTEGER NOT NULL DEFAULT 100,
  is_premium INTEGER NOT NULL DEFAULT 0,
  premium_end TEXT,
  is_bot INTEGER NOT NULL DEFAULT 0,
  usergroup TEXT DEFAULT 'user',
  verified INTEGER DEFAULT 0,
  instagram TEXT,
  interests TEXT NOT NULL DEFAULT '[]',   -- JSON array of interest ids
  images TEXT NOT NULL DEFAULT '[]',      -- JSON array of extra photo URLs
  last_login TEXT,
  last_seen_at TEXT,
  is_online INTEGER NOT NULL DEFAULT 0,
  is_banned INTEGER NOT NULL DEFAULT 0,
  created_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE devices (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER NOT NULL REFERENCES users(id),
  device_id TEXT NOT NULL,
  push_token TEXT,
  platform TEXT DEFAULT '',
  created_at TEXT NOT NULL DEFAULT (datetime('now')),
  UNIQUE(user_id, device_id)
);

-- One row per unique pair of users — the app addresses a conversation by
-- "the other user's id", so (user1_id, user2_id) is stored normalized
-- (user1_id < user2_id) and looked up regardless of which side asks.
CREATE TABLE conversations (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user1_id INTEGER NOT NULL REFERENCES users(id),
  user2_id INTEGER NOT NULL REFERENCES users(id),
  created_at TEXT NOT NULL DEFAULT (datetime('now')),
  UNIQUE(user1_id, user2_id)
);
CREATE INDEX idx_conversations_user1 ON conversations(user1_id);
CREATE INDEX idx_conversations_user2 ON conversations(user2_id);

CREATE TABLE messages (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  conversation_id INTEGER NOT NULL REFERENCES conversations(id),
  from_id INTEGER NOT NULL REFERENCES users(id),
  to_id INTEGER NOT NULL REFERENCES users(id),
  ctype TEXT NOT NULL DEFAULT 'text',   -- text | image | video | voice
  message TEXT NOT NULL DEFAULT '',
  media TEXT NOT NULL DEFAULT '',
  is_censored INTEGER NOT NULL DEFAULT 0,
  read_at TEXT,
  created_at TEXT NOT NULL DEFAULT (datetime('now'))
);
CREATE INDEX idx_messages_conversation ON messages(conversation_id, created_at);
CREATE INDEX idx_messages_to_unread ON messages(to_id, read_at);

CREATE TABLE likes (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  from_id INTEGER NOT NULL REFERENCES users(id),
  to_id INTEGER NOT NULL REFERENCES users(id),
  type TEXT NOT NULL DEFAULT 'like',   -- like | pass
  created_at TEXT NOT NULL DEFAULT (datetime('now')),
  UNIQUE(from_id, to_id)
);
CREATE INDEX idx_likes_to ON likes(to_id, type);
CREATE INDEX idx_likes_from ON likes(from_id, type);

CREATE TABLE visits (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  from_id INTEGER NOT NULL REFERENCES users(id),
  to_id INTEGER NOT NULL REFERENCES users(id),
  created_at TEXT NOT NULL DEFAULT (datetime('now'))
);
CREATE INDEX idx_visits_to ON visits(to_id, created_at);

CREATE TABLE stories (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER NOT NULL REFERENCES users(id),
  media TEXT NOT NULL,
  ctype TEXT NOT NULL DEFAULT 'image',
  created_at TEXT NOT NULL DEFAULT (datetime('now')),
  expires_at TEXT NOT NULL
);
CREATE INDEX idx_stories_user ON stories(user_id, created_at);
CREATE INDEX idx_stories_expiry ON stories(expires_at);

CREATE TABLE story_views (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  story_id INTEGER NOT NULL REFERENCES stories(id),
  user_id INTEGER NOT NULL REFERENCES users(id),
  created_at TEXT NOT NULL DEFAULT (datetime('now')),
  UNIQUE(story_id, user_id)
);

CREATE TABLE reports (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  from_id INTEGER NOT NULL REFERENCES users(id),
  to_id INTEGER NOT NULL REFERENCES users(id),
  reason TEXT DEFAULT '',
  created_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE interests (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL
);

CREATE TABLE desireds (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL
);

-- Seed data -------------------------------------------------------------

INSERT INTO interests (name) VALUES
  ('Müzik'), ('Sinema'), ('Spor'), ('Seyahat'), ('Yemek'),
  ('Sanat'), ('Kitap'), ('Dans'), ('Doğa'), ('Teknoloji');

INSERT INTO desireds (name) VALUES
  ('Ciddi ilişki'), ('Arkadaşlık'), ('Sohbet'), ('Evlilik');
