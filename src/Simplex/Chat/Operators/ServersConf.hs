{-# LANGUAGE DataKinds #-}
{-# LANGUAGE NamedFieldPuns #-}
{-# LANGUAGE OverloadedStrings #-}

-- | Parser of the file with preset servers (zenvira/servers.conf).
--
-- It is a separate module because Simplex.Chat.Operators.Zenvira uses it in a TH splice, to fail compilation if the file is invalid.
module Simplex.Chat.Operators.ServersConf where

import Data.Bifunctor (first)
import Data.ByteString.Char8 (ByteString)
import qualified Data.ByteString.Char8 as B
import Data.Either (partitionEithers)
import Data.List (nub)
import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.List.NonEmpty as L
import Data.Text (Text)
import Simplex.Chat.Types (ShortLinkContact)
import Simplex.Messaging.Encoding.String
import Simplex.Messaging.Protocol (NtfServer, ProtoServerWithAuth (..), ProtocolServer (..), SMPServerWithAuth, XFTPServerWithAuth)
import Simplex.Messaging.Transport.Client (TransportHost (..))
import Simplex.Messaging.Util (safeDecodeUtf8)

data ServersConf = ServersConf
  { smpServers :: NonEmpty SMPServerWithAuth,
    xftpServers :: NonEmpty XFTPServerWithAuth,
    ntfServers :: [NtfServer],
    chatRelays :: [(Text, ShortLinkContact)]
  }
  deriving (Show)

data ConfLine
  = CLSMP SMPServerWithAuth
  | CLXFTP XFTPServerWithAuth
  | CLNtf NtfServer
  | CLRelay (Text, ShortLinkContact)

parseServersConf :: ByteString -> Either String ServersConf
parseServersConf s = case partitionEithers $ map parseLine confLines of
  ([], ls) -> do
    smpServers <- nonEmpty' "smp" [srv | CLSMP srv <- ls]
    xftpServers <- nonEmpty' "xftp" [srv | CLXFTP srv <- ls]
    pure ServersConf {smpServers, xftpServers, ntfServers = [srv | CLNtf srv <- ls], chatRelays = [r | CLRelay r <- ls]}
  (errs, _) -> Left $ unlines errs
  where
    confLines = filter (not . B.null . snd) $ zip [1 :: Int ..] $ map strip $ B.lines s
    -- "#" is a comment only in the beginning of the line, as links contain it
    strip l = let l' = B.strip l in if "#" `B.isPrefixOf` l' then "" else l'
    parseLine (n, l) = first (\e -> "line " <> show n <> ": " <> e) $ case B.words l of
      ["relay", name, link] -> (\lnk -> CLRelay (safeDecodeUtf8 name, lnk)) <$> strDecode link
      [srv]
        | "smp://" `B.isPrefixOf` srv -> CLSMP <$> strDecode srv
        | "xftp://" `B.isPrefixOf` srv -> CLXFTP <$> strDecode srv
        | "ntf://" `B.isPrefixOf` srv -> CLNtf <$> strDecode srv
      _ -> Left "expected smp://, xftp:// or ntf:// server address, or: relay <name> <link>"
    nonEmpty' name = maybe (Left $ "no " <> name <> " servers") Right . L.nonEmpty

-- | All host names of preset servers, excluding .onion hosts
serversConfHosts :: ServersConf -> [String]
serversConfHosts ServersConf {smpServers, xftpServers, ntfServers} =
  nub $ concat $ map protoHosts (L.toList smpServers) <> map protoHosts (L.toList xftpServers) <> map srvHosts ntfServers
  where
    protoHosts (ProtoServerWithAuth srv _) = srvHosts srv
    srvHosts ProtocolServer {host} = [h | THDomainName h <- L.toList host]
