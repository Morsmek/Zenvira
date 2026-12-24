{-# LANGUAGE DataKinds #-}
{-# LANGUAGE DuplicateRecordFields #-}
{-# LANGUAGE NamedFieldPuns #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE TemplateHaskell #-}

-- | Preset operator, servers and contacts of 4D2D.
--
-- Servers are configured in 4d2d/servers.conf. The file is validated by tests and not when it is compiled:
-- a splice that calls a function of this package makes GHC load simplexmq, which fails in Android and iOS builds.
module Simplex.Chat.Operators.FourD2D where

import Data.FileEmbed (embedFile)
import qualified Data.List.NonEmpty as L
import qualified Data.Text as T
import Simplex.Chat.Operators
import Simplex.Chat.Operators.ServersConf (ServersConf (..), parseServersConf, serversConfHosts)
import Simplex.Chat.Protocol (mkRelayProfile)
import Simplex.Messaging.Agent.Env.SQLite (ServerRoles (..), allRoles)
import Simplex.Messaging.Agent.Store.Entity
import Simplex.Messaging.Protocol (NtfServer, ProtocolType (..), SMPServerWithAuth)

fourD2DServers :: ServersConf
fourD2DServers = either (error . ("4d2d/servers.conf: " <>)) id $ parseServersConf $(embedFile "4d2d/servers.conf")

-- .onion hosts are not included, clients that use them fall back to these hosts to match the operator
fourD2DDomains :: [String]
fourD2DDomains = serversConfHosts fourD2DServers

operatorFourD2D :: NewServerOperator
operatorFourD2D =
  ServerOperator
    { operatorId = DBNewEntity,
      operatorTag = Just OTFourd2d,
      tradeName = "4D2D",
      legalName = Nothing,
      serverDomains = map T.pack fourD2DDomains,
      conditionsAcceptance = CARequired Nothing,
      enabled = True,
      -- names are resolved by servers connected to the registry, it is not a part of 4D2D deployment
      smpRoles = allRoles {names = False},
      xftpRoles = allRoles
    }

fourD2DSMPServers :: [NewUserServer 'PSMP]
fourD2DSMPServers = map (presetServer True) $ L.toList smpServers
  where
    ServersConf {smpServers} = fourD2DServers

-- The server that stores invite codes: both sides have to use the same one, whichever servers they chose.
-- When it is changed, the codes created by other app versions stop working.
fourD2DInviteCodeServer :: SMPServerWithAuth
fourD2DInviteCodeServer = L.head smpServers
  where
    ServersConf {smpServers} = fourD2DServers

fourD2DXFTPServers :: [NewUserServer 'PXFTP]
fourD2DXFTPServers = map (presetServer True) $ L.toList xftpServers
  where
    ServersConf {xftpServers} = fourD2DServers

fourD2DNtfServers :: [NtfServer]
fourD2DNtfServers = ntfServers
  where
    ServersConf {ntfServers} = fourD2DServers

fourD2DChatRelays :: [NewUserChatRelay]
fourD2DChatRelays = map mkRelay chatRelays
  where
    ServersConf {chatRelays} = fourD2DServers
    mkRelay (name, link) = presetChatRelay True (mkRelayProfile name Nothing) (map T.pack fourD2DDomains) link

presetOperatorFourD2D :: PresetOperator
presetOperatorFourD2D =
  PresetOperator
    { operator = Just operatorFourD2D,
      smp = fourD2DSMPServers,
      useSMP = min 4 $ length fourD2DSMPServers,
      xftp = fourD2DXFTPServers,
      useXFTP = min 3 $ length fourD2DXFTPServers,
      chatRelays = fourD2DChatRelays,
      useChatRelays = min 2 $ length fourD2DChatRelays
    }
