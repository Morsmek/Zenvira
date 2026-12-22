{-# LANGUAGE DataKinds #-}
{-# LANGUAGE DuplicateRecordFields #-}
{-# LANGUAGE NamedFieldPuns #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE TemplateHaskell #-}

-- | Preset operator, servers and contacts of Zenvira.
--
-- Servers are configured in zenvira/servers.conf.
module Simplex.Chat.Operators.Zenvira where

import qualified Data.ByteString.Char8 as B
import Data.FileEmbed (embedFile)
import qualified Data.List.NonEmpty as L
import qualified Data.Text as T
import Language.Haskell.TH (litE, stringL)
import Simplex.Chat.Operators
import Simplex.Chat.Operators.ServersConf (ServersConf (..), parseServersConf, serversConfHosts)
import Simplex.Chat.Protocol (mkRelayProfile)
import Simplex.Messaging.Agent.Env.SQLite (ServerRoles (..), allRoles)
import Simplex.Messaging.Agent.Store.Entity
import Simplex.Messaging.Protocol (NtfServer, ProtocolType (..))

zenviraServers :: ServersConf
zenviraServers =
  either error id . parseServersConf $
    B.pack
      $( let s = $(embedFile "zenvira/servers.conf")
          in case parseServersConf s of
              Right _ -> litE $ stringL $ B.unpack s
              Left e -> fail $ "zenvira/servers.conf: " <> e
       )

-- .onion hosts are not included, clients that use them fall back to these hosts to match the operator
zenviraDomains :: [String]
zenviraDomains = serversConfHosts zenviraServers

operatorZenvira :: NewServerOperator
operatorZenvira =
  ServerOperator
    { operatorId = DBNewEntity,
      operatorTag = Just OTZenvira,
      tradeName = "Zenvira",
      legalName = Nothing,
      serverDomains = map T.pack zenviraDomains,
      conditionsAcceptance = CARequired Nothing,
      enabled = True,
      -- names are resolved by servers connected to the registry, it is not a part of Zenvira deployment
      smpRoles = allRoles {names = False},
      xftpRoles = allRoles
    }

zenviraSMPServers :: [NewUserServer 'PSMP]
zenviraSMPServers = map (presetServer True) $ L.toList smpServers
  where
    ServersConf {smpServers} = zenviraServers

zenviraXFTPServers :: [NewUserServer 'PXFTP]
zenviraXFTPServers = map (presetServer True) $ L.toList xftpServers
  where
    ServersConf {xftpServers} = zenviraServers

zenviraNtfServers :: [NtfServer]
zenviraNtfServers = ntfServers
  where
    ServersConf {ntfServers} = zenviraServers

zenviraChatRelays :: [NewUserChatRelay]
zenviraChatRelays = map mkRelay chatRelays
  where
    ServersConf {chatRelays} = zenviraServers
    mkRelay (name, link) = presetChatRelay True (mkRelayProfile name Nothing) (map T.pack zenviraDomains) link

presetOperatorZenvira :: PresetOperator
presetOperatorZenvira =
  PresetOperator
    { operator = Just operatorZenvira,
      smp = zenviraSMPServers,
      useSMP = min 4 $ length zenviraSMPServers,
      xftp = zenviraXFTPServers,
      useXFTP = min 3 $ length zenviraXFTPServers,
      chatRelays = zenviraChatRelays,
      useChatRelays = min 2 $ length zenviraChatRelays
    }
