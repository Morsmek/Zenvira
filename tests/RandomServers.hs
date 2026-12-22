{-# LANGUAGE DuplicateRecordFields #-}
{-# LANGUAGE FlexibleInstances #-}
{-# LANGUAGE GADTs #-}
{-# LANGUAGE NamedFieldPuns #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE ScopedTypeVariables #-}
{-# LANGUAGE StandaloneDeriving #-}
{-# LANGUAGE TypeSynonymInstances #-}
{-# OPTIONS_GHC -Wno-orphans #-}
{-# OPTIONS_GHC -fno-warn-ambiguous-fields #-}

module RandomServers where

import Control.Monad (replicateM)
import Data.Foldable (foldMap')
import Data.List (sortOn)
import Data.Either (isLeft)
import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.List.NonEmpty as L
import Data.Monoid (Sum (..))
import Simplex.Chat (defaultChatConfig, chooseRandomServers)
import Simplex.Chat.Controller (ChatConfig (..), PresetServers (..))
import Simplex.Chat.Operators
import Simplex.Chat.Operators.Presets
import Simplex.Chat.Operators.ServersConf (parseServersConf)
import Simplex.Chat.Operators.Zenvira
import Simplex.FileTransfer.Client.Presets (defaultXFTPServers)
import Simplex.Messaging.Agent.Env.SQLite (ServerRoles (..))
import Simplex.Messaging.Protocol (ProtoServerWithAuth (..), SProtocolType (..), UserProtocol)
import Test.Hspec

randomServersTests :: Spec
randomServersTests = describe "choosig random servers" $ do
  it "should choose 4 + 3 random SMP servers and keep the rest disabled" testRandomSMPServers
  it "should choose 3 + 3 random XFTP servers and keep the rest disabled" testRandomXFTPServers
  it "should preset only Zenvira servers" testZenviraPresets
  it "should reject invalid servers.conf" testInvalidServersConf

-- operators with more servers than are used, to test the choice of servers
testPresetServers :: PresetServers
testPresetServers =
  (presetServers defaultChatConfig)
    { operators =
        PresetOperator
          { operator = Just operatorSimpleXChat,
            smp = simplexChatSMPServers,
            useSMP = 4,
            xftp = map (presetServer True) $ L.toList defaultXFTPServers,
            useXFTP = 3,
            chatRelays = simplexChatRelays,
            useChatRelays = 2
          }
          :| [ PresetOperator
                { operator = Just operatorFlux,
                  smp = fluxSMPServers,
                  useSMP = 3,
                  xftp = fluxXFTPServers,
                  useXFTP = 3,
                  chatRelays = [],
                  useChatRelays = 0
                }
             ]
    }

testZenviraPresets :: IO ()
testZenviraPresets = do
  let PresetServers {operators = op@PresetOperator {operator, smp, xftp} :| ops, ntf} = presetServers defaultChatConfig
      ServerOperator {operatorTag, serverDomains} = operatorZenvira
  length ops `shouldBe` 0
  (operatorTag' <$> operator) `shouldBe` Just operatorTag
  length smp `shouldBe` length zenviraSMPServers
  length xftp `shouldBe` length zenviraXFTPServers
  length ntf `shouldBe` length zenviraNtfServers
  length serverDomains `shouldSatisfy` (> 0)
  operatorServersToUse SPSMP op `shouldSatisfy` (> 0)
  operatorServersToUse SPXFTP op `shouldSatisfy` (> 0)
  where
    operatorTag' ServerOperator {operatorTag} = operatorTag

testInvalidServersConf :: IO ()
testInvalidServersConf = do
  parseServersConf (smp <> xftp) `shouldSatisfy` (not . isLeft)
  parseServersConf ("# comment\n\n" <> smp <> xftp) `shouldSatisfy` (not . isLeft)
  parseServersConf smp `shouldSatisfy` isLeft
  parseServersConf xftp `shouldSatisfy` isLeft
  parseServersConf (smp <> xftp <> "smp3.example.com\n") `shouldSatisfy` isLeft
  where
    smp = "smp://AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAE=@smp1.example.com\n"
    xftp = "xftp://AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAE=@xftp1.example.com\n"

deriving instance Eq ServerRoles

deriving instance Eq (UserServer' s p)

testRandomSMPServers :: IO ()
testRandomSMPServers = do
  [srvs1, srvs2, srvs3] <-
    replicateM 3 $
      checkEnabled SPSMP 7 False =<< chooseRandomServers testPresetServers
  (srvs1 == srvs2 && srvs2 == srvs3) `shouldBe` False -- && to avoid rare failures

testRandomXFTPServers :: IO ()
testRandomXFTPServers = do
  [srvs1, srvs2, srvs3] <-
    replicateM 3 $
      checkEnabled SPXFTP 6 False =<< chooseRandomServers testPresetServers
  (srvs1 == srvs2 && srvs2 == srvs3) `shouldBe` False -- && to avoid rare failures

checkEnabled :: UserProtocol p => SProtocolType p -> Int -> Bool -> NonEmpty (PresetOperator) -> IO [NewUserServer p]
checkEnabled p n allUsed presetOps' = do
  let PresetServers {operators = presetOps} = testPresetServers
      presetSrvs = sortOn server' $ concatMap (pServers p) presetOps
      srvs' = sortOn server' $ concatMap (pServers p) presetOps'
      Sum toUse = foldMap' (Sum . operatorServersToUse p) presetOps
      Sum toUse' = foldMap' (Sum . operatorServersToUse p) presetOps'
  length presetOps `shouldBe` length presetOps'
  toUse `shouldBe` toUse'
  srvs' == presetSrvs `shouldBe` allUsed
  map enable srvs' `shouldBe` map enable presetSrvs
  let enbldSrvs = filter (\UserServer {enabled} -> enabled) srvs'
  toUse `shouldBe` n
  length enbldSrvs `shouldBe` n
  pure enbldSrvs
  where
    server' UserServer {server = ProtoServerWithAuth srv _} = srv
    enable :: forall p. NewUserServer p -> NewUserServer p
    enable srv = (srv :: NewUserServer p) {enabled = False}
