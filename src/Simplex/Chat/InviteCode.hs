{-# LANGUAGE DataKinds #-}
{-# LANGUAGE DuplicateRecordFields #-}
{-# LANGUAGE NamedFieldPuns #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE ScopedTypeVariables #-}

-- | Invite codes: a one-time invitation link is stored on the message server, encrypted with the key derived from the code.
-- Threat model: docs/4d2d/INVITE_CODES.md
module Simplex.Chat.InviteCode
  ( InviteCode,
    randomInviteCode,
    createInviteCodeConn,
    getInviteCodeLink,
  )
where

import Control.Concurrent.STM
import Control.Monad (when)
import Control.Monad.Except
import Control.Monad.Reader
import Crypto.KDF.Scrypt (Parameters (..))
import qualified Crypto.KDF.Scrypt as Scrypt
import Crypto.Random (ChaChaDRG)
import Data.Aeson (FromJSON (..), ToJSON (..))
import qualified Data.Attoparsec.ByteString.Char8 as A
import Data.Bifunctor (first)
import Data.Bits ((.&.))
import Data.ByteString (ByteString)
import qualified Data.ByteString as BS
import qualified Data.ByteString.Char8 as B
import Data.Char (toUpper)
import Data.Text.Encoding (encodeUtf8)
import Simplex.Messaging.Agent (createConnectionForLink, prepareConnectionLink)
import Simplex.Messaging.Agent.Client (AgentClient (..), agentDRG, cryptoError, getQueueLink)
import Simplex.Messaging.Agent.Protocol
import Simplex.Messaging.Agent.Store.DB (FromField (..), ToField (..), fromTextField_)
import Simplex.Messaging.Client (NetworkRequestMode)
import qualified Simplex.Messaging.Crypto as C
import qualified Simplex.Messaging.Crypto.Ratchet as CR
import qualified Simplex.Messaging.Crypto.ShortLink as SL
import Simplex.Messaging.Encoding
import Simplex.Messaging.Encoding.String
import Simplex.Messaging.Protocol (EncDataBytes (..), ProtoServerWithAuth (..), SMPServerWithAuth, SubscriptionMode (..))
import Simplex.Messaging.Util (eitherToMaybe, safeDecodeUtf8)

newtype InviteCode = InviteCode ByteString
  deriving (Eq, Show)

codeLength :: Int
codeLength = 8

-- 32 symbols, without the letters that are mistaken for digits or for each other
codeAlphabet :: ByteString
codeAlphabet = "0123456789ABCDEFGHJKMNPQRSTVWXYZ"

instance StrEncoding InviteCode where
  strEncode (InviteCode s) = let (s1, s2) = B.splitAt (codeLength `div` 2) s in s1 <> "-" <> s2
  strP = do
    s <- B.map symbol . B.filter (/= '-') <$> A.takeWhile1 (A.inClass "0-9A-Za-z-")
    when (B.length s /= codeLength || B.any (`B.notElem` codeAlphabet) s) $ fail "bad invite code"
    pure $ InviteCode s
    where
      symbol c = case toUpper c of
        'O' -> '0'
        'I' -> '1'
        'L' -> '1'
        c' -> c'

instance ToJSON InviteCode where
  toJSON = strToJSON
  toEncoding = strToJEncoding

instance FromJSON InviteCode where
  parseJSON = strParseJSON "InviteCode"

instance ToField InviteCode where toField = toField . safeDecodeUtf8 . strEncode

instance FromField InviteCode where fromField = fromTextField_ $ eitherToMaybe . strDecode . encodeUtf8

randomInviteCode :: TVar ChaChaDRG -> IO InviteCode
randomInviteCode g = InviteCode . B.pack . map symbol . BS.unpack <$> atomically (C.randomBytes codeLength g)
  where
    symbol w = B.index codeAlphabet $ fromIntegral $ w .&. 31

-- The code has only 40 bits, and the server that stores the link can try all codes: scrypt makes each attempt expensive.
-- Changing the parameters, the salt or the server makes the codes of other app versions invalid.
inviteCodeKey :: SMPServerWithAuth -> InviteCode -> LinkKey
inviteCodeKey (ProtoServerWithAuth srv _) (InviteCode s) =
  LinkKey $ Scrypt.generate Parameters {n = 65536, r = 8, p = 1, outputLength = 32} s salt
  where
    salt = "4D2D invite code 1 " <> strEncode srv

-- | Creates a contact address with the invitation link as its data. This address is never shown and does not accept requests.
createInviteCodeConn :: AgentClient -> NetworkRequestMode -> UserId -> SMPServerWithAuth -> InviteCode -> ConnShortLink 'CMInvitation -> ExceptT AgentErrorType IO ConnId
createInviteCodeConn a nm userId srv code invLink = do
  rootKey <- liftIO $ atomically $ C.generateKeyPair $ agentDRG a
  (ccLink, params) <- prepareConnectionLink a userId rootKey "" True Nothing CR.IKPQOff False (Just srv)
  let userData = UserLinkData $ strEncode invLink
      linkData = UserContactLinkData UserContactData {direct = False, owners = [], relays = [], userData, ratchetKeys = Nothing}
  createConnectionForLink a nm userId False ccLink params {plpLinkKey = inviteCodeKey srv code} linkData SMOnlyCreate

getInviteCodeLink :: AgentClient -> NetworkRequestMode -> UserId -> SMPServerWithAuth -> InviteCode -> ExceptT AgentErrorType IO (ConnShortLink 'CMInvitation)
getInviteCodeLink a nm userId srvAuth@(ProtoServerWithAuth srv _) code = do
  let (linkId, k) = SL.contactShortLinkKdf $ inviteCodeKey srvAuth code
  (_, (_, EncDataBytes d)) <- ExceptT $ runExceptT (getQueueLink a nm userId srv linkId) `runReaderT` agentEnv a
  liftEither $ do
    (nonce, Tail ct) <- decode $ smpDecode d
    (_sig :: C.Signature 'C.Ed25519, Tail s) <- decode . smpDecode =<< first cryptoError (C.sbDecrypt k nonce ct)
    ld <- decode $ smpDecode s
    decode $ strDecode $ invLinkData ld
  where
    invLinkData :: ConnLinkData 'CMContact -> ByteString
    invLinkData (ContactLinkData _ UserContactData {userData = UserLinkData link}) = link
    decode = first (const $ AGENT $ A_LINK "invite code data")
