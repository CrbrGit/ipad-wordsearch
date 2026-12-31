#!/usr/bin/env bash
# Fails if the app could track, pull in third-party code, or use the network.
# Usage: scripts/check_privacy.sh [path/to/GameApp.app]
set -euo pipefail
cd "$(dirname "$0")/.."
bad=0
fail() { echo "FAIL: $1"; bad=1; }

patterns='URLSession|URLRequest|NWConnection|NWListener|NWBrowser|import Network|CFSocket|CFStream|WKWebView|WebKit|SafariServices|AsyncImage|StoreKit|AdSupport|AppTrackingTransparency|AdServices|CloudKit|GameKit|MultipeerConnectivity|Analytics|Firebase|https?://'
if grep -rnE "$patterns" App Packages/GameCore/Sources --include='*.swift'; then
  fail "networking, store or tracking API, or an address, in the sources"
fi
if grep -nE '^ *(url|github):' project.yml || grep -n '\.package(' Packages/GameCore/Package.swift; then
  fail "third-party package"
fi
grep -q 'NSPrivacyTracking</key>' App/PrivacyInfo.xcprivacy || fail "privacy manifest incomplete"

if [ $# -gt 0 ]; then
  app=$1
  [ -f "$app/PrivacyInfo.xcprivacy" ] || fail "privacy manifest not in the app"
  embedded=
  [ -d "$app/Frameworks" ] && embedded=$(ls "$app/Frameworks")
  case "$app" in
    *-iphonesimulator/*)
      # Xcode 26 puts Apple's test frameworks into the app it builds for testing. Never accepted in an ipa.
      embedded=$(printf '%s\n' "$embedded" | grep -vxE 'libXCTest(BundleInject|SwiftSupport)\.dylib|(Testing|XCTAutomationSupport|XCTest|XCTestCore|XCTestSupport|XCUIAutomation|XCUnit)\.framework' || true)
      ;;
  esac
  if [ -n "$embedded" ]; then echo "$embedded"; fail "embedded frameworks"; fi
  for binary in "$app/GameApp" "$app"/*.dylib; do
    [ -f "$binary" ] || continue
    if otool -L "$binary" | grep -E '/(Network|WebKit|SafariServices|StoreKit|AdSupport|AppTrackingTransparency|AdServices|CloudKit|GameKit|MultipeerConnectivity)\.framework'; then
      fail "$binary links a networking or store framework"
    fi
    if nm -u "$binary" 2>/dev/null | grep -E '_OBJC_CLASS_\$_NSURL(Connection|Session)|_nw_connection_create|_getaddrinfo|_CFSocketCreate'; then
      fail "$binary uses networking symbols"
    fi
  done
fi
[ $bad -eq 0 ] && echo "privacy check passed"
exit $bad
