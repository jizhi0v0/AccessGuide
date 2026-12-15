#!/bin/zsh
set -eu
cd "${0:A:h}"
swift build -c release --product Demo
bin=$(swift build -c release --show-bin-path)
app=AccessGuide.app
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>AccessGuide</string>
<key>CFBundleIdentifier</key><string>example.local.AccessGuide</string>
<key>CFBundleName</key><string>AccessGuide</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>CFBundleLocalizations</key><array><string>en</string><string>zh-Hans</string><string>zh-Hant</string><string>ja</string><string>ko</string><string>fr</string><string>de</string><string>es</string></array>
</dict></plist>
PLIST
cp "$bin/Demo" "$app/Contents/MacOS/AccessGuide"
ditto "$bin/AccessGuide_AccessGuide.bundle" "$app/Contents/Resources/AccessGuide_AccessGuide.bundle"
codesign --force --sign - "$app"
