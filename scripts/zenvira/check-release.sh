#!/bin/bash
# Fails while the values that have to be set before a release are placeholders, see docs/zenvira.

cd "$(dirname "$0")/../.." || exit 2
failed=0

check() { # <what to do> <pattern> <file>...
  local todo=$1 pattern=$2 found
  shift 2
  for f in "$@"; do
    if [ ! -f "$f" ]; then echo "check-release.sh: no file $f" >&2; exit 2; fi
  done
  if found=$(grep -nE -- "$pattern" "$@" /dev/null); then
    echo "TODO: $todo"
    echo "$found" | cut -c1-160 | sed 's/^/  /'
    failed=1
  fi
}

www=apps/multiplatform/common/src/commonMain/resources/assets/www
check "set the addresses of the servers" 'zenvira\.example' zenvira/servers.conf
check "set the hosts of the verified links" 'zenvira\.example' apps/multiplatform/android/src/main/AndroidManifest.xml "apps/ios/SimpleX (iOS).entitlements"
check "set the TURN server and its credential" 'zenvira\.example|REPLACE_TURN_CREDENTIAL' packages/simplex-chat-webrtc/src/call.ts "$www/call.js" apps/ios/Shared/Views/Call/WebRTCClient.swift
check "complete the privacy policy" 'DRAFT|\[[A-Za-z][^]]*\]([^(]|$)' PRIVACY.md

# the app shows the policy compiled into it, and links to the version in this commit
commit=$(sed -n 's/^usageConditionsCommit = "\(.*\)"$/\1/p' src/Simplex/Chat/Operators.hs)
if ! git show "$commit:PRIVACY.md" 2>/dev/null | cmp -s - PRIVACY.md; then
  echo "TODO: commit PRIVACY.md, then set usageConditionsCommit in src/Simplex/Chat/Operators.hs to that commit"
  failed=1
fi

if [ "$failed" -eq 0 ]; then echo "No placeholders found"; fi
exit "$failed"
