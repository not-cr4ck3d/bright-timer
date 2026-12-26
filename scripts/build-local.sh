#!/bin/bash
# Builds a test copy of the app without Xcode, for this Mac only. It reuses the icon from the
# BrightTimer in Applications, which isn't changed.
set -euo pipefail
cd "$(dirname "$0")/.."

installed=/Applications/BrightTimer.app
folder="$HOME/Downloads/BrightTimer test"
app="$folder/BrightTimer.app"
version=$(sed -n 's/.*MARKETING_VERSION = \(.*\);/\1/p' BrightTimer.xcodeproj/project.pbxproj | head -1)

if [ ! -d "$installed" ]; then
    echo "BrightTimer isn't in Applications." >&2
    exit 1
fi
if [ -e "$app" ]; then
    echo "There is already a test copy in \"$folder\". Move it to the Trash first." >&2
    exit 1
fi

sources=()
while IFS= read -r file; do sources+=("$file"); done < <(find Sources -name '*.swift')

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
xcrun swiftc -O -wmo -swift-version 5 -target "$(uname -m)-apple-macos14.0" "${sources[@]}" -o "$work/BrightTimer"

mkdir -p "$folder"
ditto "$installed" "$app"
cp "$work/BrightTimer" "$app/Contents/MacOS/BrightTimer"
plutil -replace CFBundleShortVersionString -string "$version" "$app/Contents/Info.plist"
scripts/build-m1ddc.sh "$app/Contents"
codesign --force --options runtime --sign - "$app"
codesign --verify --deep --strict "$app"

echo "Built BrightTimer $version in \"$folder\"."
echo "Quit BrightTimer from the menu bar, then open the test copy."
