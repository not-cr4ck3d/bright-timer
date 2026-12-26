#!/bin/bash
# Builds the bundled m1ddc helper into an app: build-m1ddc.sh <path to the app's Contents folder>
# Runs in the Xcode build before the app itself is signed.
set -euo pipefail

contents="$1"
vendor="$(cd "$(dirname "$0")/../Vendor/m1ddc" && pwd)"

mkdir -p "$contents/Helpers" "$contents/Resources"
cd "$vendor"
xcrun --sdk "${SDKROOT:-macosx}" clang -target arm64-apple-macos14.0 -Os -fmodules -Wall -Wextra -Werror \
  -fstack-protector-strong -ftrivial-auto-var-init=zero -D_FORTIFY_SOURCE=2 \
  -I headers sources/*.m \
  -framework CoreDisplay \
  -o "$contents/Helpers/m1ddc"
strip -x "$contents/Helpers/m1ddc"
codesign --force --options runtime --sign "${EXPANDED_CODE_SIGN_IDENTITY:--}" "$contents/Helpers/m1ddc"
cp LICENSE "$contents/Resources/m1ddc-LICENSE.txt"
