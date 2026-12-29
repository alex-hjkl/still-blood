#!/usr/bin/env bash
set -euo pipefail

version="${1:?expected X.Y.Z}"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
archive="build/StillBlood-v$version-macos-arm64.zip"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

ditto -c -k --keepParent build/StillBlood.app "$tmp/app.zip"
ditto -x -k "$tmp/app.zip" "$tmp/unpacked"
app="$tmp/unpacked/StillBlood.app"
codesign --verify --deep --strict "$app"
test "$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")" = "$version"
exe="$app/Contents/MacOS/StillBlood"
lipo "$exe" -verify_arch arm64
test "$("$exe" --version)" = "Still Blood $version"
mv "$tmp/app.zip" "$archive"
echo "Verified $archive"
