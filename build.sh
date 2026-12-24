#!/bin/zsh
set -eu
cd "$(dirname "$0")"
version=$(awk '/^## / {print $2; exit}' CHANGELOG.md)
build=$(awk '/^## / {gsub(/[()]/, "", $3); print $3; exit}' CHANGELOG.md)
if [[ ! "$version" =~ '^[0-9]+[.][0-9]+[.][0-9]+$' || ! "$build" =~ '^[1-9][0-9]*$' ]]; then
    echo "Expected a release heading like ## 1.3.0 (2) in CHANGELOG.md" >&2
    exit 1
fi
app=Downstream.app/Contents
mkdir -p "$app/MacOS" "$app/Resources" .cache
swiftc -target "$(uname -m)-apple-macos27.0" -swift-version 6 -O -module-cache-path .cache Sources/*.swift -o "$app/MacOS/Downstream"
if [[ ! -f "$app/Resources/AppIcon.icns" || Icon.swift -nt "$app/Resources/AppIcon.icns" ]]; then
    swift -module-cache-path .cache Icon.swift
    iconutil -c icns .cache/AppIcon.iconset -o "$app/Resources/AppIcon.icns"
fi
cat > "$app/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>LSMinimumSystemVersion</key><string>27.0</string>
<key>CFBundleIdentifier</key><string>local.mote.Downstream</string>
<key>CFBundleName</key><string>Downstream</string>
<key>CFBundleExecutable</key><string>Downstream</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>$build</string>
<key>CFBundleShortVersionString</key><string>$version</string>
<key>NSDownloadsFolderUsageDescription</key><string>Save videos to your selected Downloads folder.</string>
</dict></plist>
PLIST
cp CHANGELOG.md "$app/Resources/"
codesign --force --sign - Downstream.app
codesign --verify --strict Downstream.app
