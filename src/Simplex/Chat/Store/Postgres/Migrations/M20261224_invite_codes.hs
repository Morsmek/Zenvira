{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE QuasiQuotes #-}

module Simplex.Chat.Store.Postgres.Migrations.M20261224_invite_codes where

import Data.Text (Text)
import Text.RawString.QQ (r)

m20261224_invite_codes :: Text
m20261224_invite_codes =
  [r|
CREATE TABLE invite_codes(
  invite_code_id BIGINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
  user_id BIGINT NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
  connection_id BIGINT UNIQUE REFERENCES connections(connection_id) ON DELETE SET NULL,
  agent_conn_id BYTEA NOT NULL UNIQUE,
  code TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL
);

CREATE INDEX idx_invite_codes_user_id ON invite_codes(user_id);
|]

down_m20261224_invite_codes :: Text
down_m20261224_invite_codes =
  [r|
DROP INDEX idx_invite_codes_user_id;

DROP TABLE invite_codes;
|]
