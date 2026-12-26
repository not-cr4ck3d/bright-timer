#!/bin/bash
# Builds and runs the checks in Tests. Give a folder to also save pictures of the controls there.
set -euo pipefail
cd "$(dirname "$0")/.."

output=$(mktemp -d)
trap 'rm -rf "$output"' EXIT

sources=()
while IFS= read -r file; do sources+=("$file"); done < <(find Sources -name '*.swift' ! -name BrightTimerApp.swift)

xcrun swiftc -swift-version 5 -target "$(uname -m)-apple-macos14.0" "${sources[@]}" Tests/main.swift -o "$output/tests"
"$output/tests" "$@"
