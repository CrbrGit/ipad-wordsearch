#!/usr/bin/env bash
# Puts XcodeGen into .work and prints the folder of its program. Much faster than Homebrew on a new machine.
set -euo pipefail
cd "$(dirname "$0")/.."
version=2.49.1
sum=85a9fc411a8d0c1679093b9cd56f6cc4d6b360758eb8a0819cc730e10730f63b
mkdir -p .work
curl -fsSL -o .work/xcodegen.zip "https://github.com/yonaskolb/XcodeGen/releases/download/$version/xcodegen.zip"
echo "$sum  .work/xcodegen.zip" | shasum -a 256 -c - >&2
rm -rf .work/xcodegen
unzip -q .work/xcodegen.zip -d .work
echo "$PWD/.work/xcodegen/bin"
