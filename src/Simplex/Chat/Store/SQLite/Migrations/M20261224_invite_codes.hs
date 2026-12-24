{-# LANGUAGE QuasiQuotes #-}

module Simplex.Chat.Store.SQLite.Migrations.M20261224_invite_codes where

import Database.SQLite.Simple (Query)
import Database.SQLite.Simple.QQ (sql)

m20261224_invite_codes :: Query
m20261224_invite_codes =
  [sql|
CREATE TABLE invite_codes(
  invite_code_id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER NOT NULL REFERENCES users ON DELETE CASCADE,
  connection_id INTEGER UNIQUE REFERENCES connections ON DELETE SET NULL,
  agent_conn_id BLOB NOT NULL UNIQUE,
  code TEXT NOT NULL,
  created_at TEXT NOT NULL
) STRICT;

CREATE INDEX idx_invite_codes_user_id ON invite_codes(user_id);
|]

down_m20261224_invite_codes :: Query
down_m20261224_invite_codes =
  [sql|
DROP INDEX idx_invite_codes_user_id;

DROP TABLE invite_codes;
|]
