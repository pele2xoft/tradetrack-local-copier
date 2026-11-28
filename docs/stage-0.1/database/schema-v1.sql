PRAGMA foreign_keys = ON;
PRAGMA journal_mode = WAL;

CREATE TABLE IF NOT EXISTS schema_migrations (
  version INTEGER PRIMARY KEY,
  applied_utc TEXT NOT NULL,
  description TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS accounts (
  account_id TEXT PRIMARY KEY,
  role TEXT NOT NULL CHECK(role IN ('MASTER','FOLLOWER')),
  label TEXT NOT NULL,
  login TEXT NOT NULL,
  server TEXT NOT NULL,
  currency TEXT NOT NULL,
  margin_mode TEXT NOT NULL CHECK(margin_mode IN ('HEDGING','NETTING','EXCHANGE','UNKNOWN')),
  terminal_instance_id TEXT NOT NULL,
  enabled INTEGER NOT NULL DEFAULT 1 CHECK(enabled IN (0,1)),
  created_utc TEXT NOT NULL,
  updated_utc TEXT NOT NULL,
  UNIQUE(login, server, terminal_instance_id)
);

CREATE TABLE IF NOT EXISTS risk_profiles (
  profile_id TEXT PRIMARY KEY,
  account_id TEXT NOT NULL REFERENCES accounts(account_id),
  revision INTEGER NOT NULL,
  sizing_mode TEXT NOT NULL CHECK(sizing_mode IN ('PERCENT_RISK','PROPORTIONAL','MULTIPLIER','FIXED_LOT')),
  sizing_value REAL NOT NULL CHECK(sizing_value > 0),
  equity_basis TEXT NOT NULL DEFAULT 'EQUITY' CHECK(equity_basis IN ('EQUITY','BALANCE')),
  max_trade_risk_money REAL,
  max_trade_risk_pct REAL,
  max_daily_loss_money REAL,
  max_daily_loss_pct REAL,
  max_open_risk_money REAL,
  max_volume REAL,
  max_entries_per_day INTEGER,
  max_concurrent_positions INTEGER,
  max_margin_utilisation_pct REAL,
  require_stop INTEGER NOT NULL DEFAULT 1 CHECK(require_stop IN (0,1)),
  enabled INTEGER NOT NULL DEFAULT 0 CHECK(enabled IN (0,1)),
  created_utc TEXT NOT NULL,
  UNIQUE(account_id, revision)
);

CREATE TABLE IF NOT EXISTS symbol_mappings (
  mapping_id TEXT PRIMARY KEY,
  follower_account_id TEXT NOT NULL REFERENCES accounts(account_id),
  master_symbol TEXT NOT NULL,
  follower_symbol TEXT NOT NULL,
  enabled INTEGER NOT NULL DEFAULT 1 CHECK(enabled IN (0,1)),
  verified_contract_size REAL,
  verified_tick_size REAL,
  verified_utc TEXT,
  UNIQUE(follower_account_id, master_symbol)
);

CREATE TABLE IF NOT EXISTS execution_groups (
  group_id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  source_policy TEXT NOT NULL DEFAULT 'MANUAL_ONLY' CHECK(source_policy='MANUAL_ONLY'),
  enabled INTEGER NOT NULL DEFAULT 0 CHECK(enabled IN (0,1)),
  created_utc TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS commands (
  command_id TEXT PRIMARY KEY,
  command_type TEXT NOT NULL,
  origin TEXT NOT NULL CHECK(origin IN ('MASTER_MANUAL','DASHBOARD')),
  source_account_id TEXT REFERENCES accounts(account_id),
  source_position_identifier TEXT,
  source_logical_id TEXT,
  instrument TEXT NOT NULL,
  side TEXT,
  payload TEXT NOT NULL,
  payload_hash TEXT NOT NULL,
  expires_utc TEXT,
  state TEXT NOT NULL,
  created_utc TEXT NOT NULL,
  updated_utc TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS command_targets (
  command_id TEXT NOT NULL REFERENCES commands(command_id),
  target_account_id TEXT NOT NULL REFERENCES accounts(account_id),
  risk_profile_id TEXT REFERENCES risk_profiles(profile_id),
  risk_profile_revision INTEGER,
  state TEXT NOT NULL,
  result_code TEXT,
  result_detail TEXT,
  updated_utc TEXT NOT NULL,
  PRIMARY KEY(command_id, target_account_id)
);

CREATE TABLE IF NOT EXISTS master_positions (
  source_logical_id TEXT PRIMARY KEY,
  master_account_id TEXT NOT NULL REFERENCES accounts(account_id),
  position_identifier TEXT NOT NULL,
  current_ticket TEXT,
  symbol TEXT NOT NULL,
  side TEXT NOT NULL CHECK(side IN ('BUY','SELL')),
  volume REAL NOT NULL,
  open_price REAL,
  stop_loss REAL,
  take_profit REAL,
  origin_reason TEXT NOT NULL,
  eligible INTEGER NOT NULL CHECK(eligible IN (0,1)),
  source_revision INTEGER NOT NULL,
  status TEXT NOT NULL,
  opened_utc TEXT,
  updated_utc TEXT NOT NULL,
  UNIQUE(master_account_id, position_identifier)
);

CREATE TABLE IF NOT EXISTS follower_positions (
  follower_position_id TEXT PRIMARY KEY,
  follower_account_id TEXT NOT NULL REFERENCES accounts(account_id),
  source_logical_id TEXT NOT NULL REFERENCES master_positions(source_logical_id),
  position_identifier TEXT,
  position_ticket TEXT,
  symbol TEXT NOT NULL,
  side TEXT NOT NULL,
  volume REAL NOT NULL,
  stop_loss REAL,
  take_profit REAL,
  status TEXT NOT NULL,
  last_confirmed_utc TEXT,
  UNIQUE(follower_account_id, source_logical_id)
);

CREATE TABLE IF NOT EXISTS position_allocations (
  allocation_id TEXT PRIMARY KEY,
  follower_account_id TEXT NOT NULL REFERENCES accounts(account_id),
  source_logical_id TEXT NOT NULL REFERENCES master_positions(source_logical_id),
  symbol TEXT NOT NULL,
  signed_volume REAL NOT NULL,
  entry_price REAL,
  stop_loss REAL,
  take_profit REAL,
  status TEXT NOT NULL,
  updated_utc TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS trade_events (
  event_id TEXT PRIMARY KEY,
  account_id TEXT NOT NULL REFERENCES accounts(account_id),
  boot_id TEXT NOT NULL,
  sequence INTEGER NOT NULL,
  event_type TEXT NOT NULL,
  logical_position_id TEXT,
  payload TEXT NOT NULL,
  checksum TEXT NOT NULL,
  created_utc TEXT NOT NULL,
  ingested_utc TEXT NOT NULL,
  UNIQUE(account_id, boot_id, sequence)
);

CREATE TABLE IF NOT EXISTS execution_attempts (
  attempt_id TEXT PRIMARY KEY,
  command_id TEXT NOT NULL REFERENCES commands(command_id),
  target_account_id TEXT NOT NULL REFERENCES accounts(account_id),
  attempt_no INTEGER NOT NULL,
  request_hash TEXT NOT NULL,
  broker_retcode INTEGER,
  broker_order_ticket TEXT,
  broker_deal_ticket TEXT,
  position_identifier TEXT,
  requested_volume REAL,
  filled_volume REAL,
  fill_price REAL,
  state TEXT NOT NULL,
  error_text TEXT,
  submitted_utc TEXT,
  confirmed_utc TEXT,
  UNIQUE(command_id, target_account_id, attempt_no)
);

CREATE TABLE IF NOT EXISTS account_heartbeats (
  account_id TEXT NOT NULL REFERENCES accounts(account_id),
  boot_id TEXT NOT NULL,
  sequence INTEGER NOT NULL,
  terminal_connected INTEGER NOT NULL,
  trade_allowed INTEGER NOT NULL,
  ea_state TEXT NOT NULL,
  snapshot_revision INTEGER,
  last_event_sequence INTEGER,
  observed_utc TEXT NOT NULL,
  PRIMARY KEY(account_id, boot_id, sequence)
);

CREATE TABLE IF NOT EXISTS daily_risk (
  account_id TEXT NOT NULL REFERENCES accounts(account_id),
  trading_day TEXT NOT NULL,
  realised_pnl REAL NOT NULL DEFAULT 0,
  floating_pnl REAL NOT NULL DEFAULT 0,
  entries_count INTEGER NOT NULL DEFAULT 0,
  open_risk REAL NOT NULL DEFAULT 0,
  locked INTEGER NOT NULL DEFAULT 0 CHECK(locked IN (0,1)),
  updated_utc TEXT NOT NULL,
  PRIMARY KEY(account_id, trading_day)
);

CREATE TABLE IF NOT EXISTS audit_log (
  audit_id INTEGER PRIMARY KEY AUTOINCREMENT,
  utc TEXT NOT NULL,
  actor TEXT NOT NULL,
  action TEXT NOT NULL,
  account_id TEXT,
  command_id TEXT,
  severity TEXT NOT NULL,
  detail TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_commands_state_created ON commands(state, created_utc);
CREATE INDEX IF NOT EXISTS idx_events_account_ingested ON trade_events(account_id, ingested_utc);
CREATE INDEX IF NOT EXISTS idx_follower_positions_source ON follower_positions(source_logical_id, status);
CREATE INDEX IF NOT EXISTS idx_allocations_symbol_status ON position_allocations(follower_account_id, symbol, status);
CREATE INDEX IF NOT EXISTS idx_audit_utc ON audit_log(utc);

INSERT OR IGNORE INTO schema_migrations(version, applied_utc, description)
VALUES (1, datetime('now'), 'Initial Stage 0.1 schema baseline');
