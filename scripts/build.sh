#!/usr/bin/env bash
# Runs on a Mac with Xcode 26 or later.
#   scripts/build.sh sim          build for the simulator and run all static checks
#   scripts/build.sh test [name]  UI tests; name is a simulator, default "iPad Pro 13-inch (M5)";
#                                 set SIMULATOR_OS to choose its version
#   scripts/build.sh ipa          unsigned ipa in build/ for AltStore or SideStore
set -euo pipefail
cd "$(dirname "$0")/.."
xcodegen generate --quiet
common=(-project GameApp.xcodeproj -scheme GameApp -derivedDataPath build/dd CODE_SIGNING_ALLOWED=NO)
quiet() { xcodebuild "$@" -quiet; }

case "${1:-sim}" in
  sim)
    quiet build-for-testing "${common[@]}" -destination 'generic/platform=iOS Simulator'
    app=build/dd/Build/Products/Debug-iphonesimulator/GameApp.app
    scripts/check_privacy.sh "$app"
    python3 scripts/check_strings.py build/dd/Build/Intermediates.noindex
    ;;
  test)
    device=${2:-iPad Pro 13-inch (M5)}
    out="build/$(echo "$device" | tr -c 'A-Za-z0-9\n' '_').xcresult"
    rm -rf "$out"
    set +e
    xcodebuild test-without-building "${common[@]}" -destination "platform=iOS Simulator,name=$device${SIMULATOR_OS:+,OS=$SIMULATOR_OS}" \
      -resultBundlePath "$out" -test-timeouts-enabled YES -default-test-execution-time-allowance 240 \
      | grep --line-buffered -E '^(Test|✔|✘|◇ Test|\*\*)|error:|failed|passed'
    status=${PIPESTATUS[0]}
    set -e
    xcrun xcresulttool get test-results summary --path "$out" | grep -E '"(result|passedTests|failedTests|skippedTests)"'
    exit "$status"
    ;;
  ipa)
    name=$(sed -n 's/^# ipa: //p' project.yml)
    rm -rf build/GameApp.xcarchive build/Payload "build/$name.ipa"
    quiet archive "${common[@]}" -configuration Release -destination 'generic/platform=iOS' -archivePath build/GameApp.xcarchive
    scripts/check_privacy.sh build/GameApp.xcarchive/Products/Applications/GameApp.app
    cp -R build/GameApp.xcarchive/Products/Applications build/Payload
    (cd build && zip -qry "$name.ipa" Payload -x '*.DS_Store' && rm -rf Payload)
    ls -l "build/$name.ipa"
    ;;
  *) echo "Unknown command: $1" >&2; exit 2 ;;
esac
