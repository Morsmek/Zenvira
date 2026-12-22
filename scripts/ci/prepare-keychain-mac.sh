#!/bin/bash

security create-keychain -p "" simplex.keychain
security set-keychain-settings -u simplex.keychain
security add-certificates -k simplex.keychain "Developer ID Application: YOUR COMPANY (TEAM ID).cer"
security add-certificates -k simplex.keychain "Developer ID Certification Authority.cer"
# Private key with access from any app
security import "Your Company.p12" -P "" -k simplex.keychain -A
# Public key
security import "Your Company.pem" -k simplex.keychain
