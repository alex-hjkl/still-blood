#!/usr/bin/env bash
set -euo pipefail

if [[ "$(uname -s)" != Darwin ]]; then
    echo "This script requires macOS." >&2
    exit 1
fi

project_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$project_dir"

mkdir -p build
blood pkg fetch
blood build --release -o build/StillBlood

bundle="build/StillBlood.app"
rm -rf "$bundle"
mkdir -p "$bundle/Contents/MacOS" "$bundle/Contents/Resources"
cp build/StillBlood "$bundle/Contents/MacOS/StillBlood"
cp assets/app-icon/still-blood.icns "$bundle/Contents/Resources/StillBlood.icns"
cp assets/app-icon/still-blood.png "$bundle/Contents/Resources/still-blood.png"

cat > "$bundle/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDisplayName</key>
    <string>StillBlood</string>
    <key>CFBundleName</key>
    <string>StillBlood</string>
    <key>CFBundleExecutable</key>
    <string>StillBlood</string>
    <key>CFBundleIdentifier</key>
    <string>com.still.blood</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>0.1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleIconFile</key>
    <string>StillBlood.icns</string>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
PLIST

codesign --force --sign - "$bundle"
codesign --verify --deep --strict "$bundle"
echo "Built $bundle"
