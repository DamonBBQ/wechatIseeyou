#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
swift build -c release --product wechattweak
name="wechatIseeyou"
swift build -c release --product "$name"
bin="$(swift build -c release --show-bin-path)"
version="$("$bin/wechattweak" --version)"
app=".build/$name.app"
contents="$app/Contents"
icons=".build/Monitor.iconset"
mkdir -p "$contents"/{MacOS,Helpers,Resources} "$icons"
swift tools/monitor-icon.swift "$icons"
iconutil -c icns "$icons" -o "$contents/Resources/Monitor.icns"
install -m 755 "$bin/$name" "$contents/MacOS/$name"
install -m 755 "$bin/wechattweak" "$contents/Helpers/wechattweak"
cp config.json LICENSE "$contents/Resources/"
cat > "$contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key><string>$name</string>
    <key>CFBundleIdentifier</key><string>com.damonbbq.WeChatMonitor</string>
    <key>CFBundleName</key><string>$name</string>
    <key>CFBundleDisplayName</key><string>$name</string>
    <key>CFBundleIconFile</key><string>Monitor</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>$version</string>
    <key>CFBundleVersion</key><string>$version</string>
    <key>CFBundleDevelopmentRegion</key><string>zh-Hans</string>
    <key>LSMinimumSystemVersion</key><string>12.0</string>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST
plutil -lint "$contents/Info.plist"
codesign --force --sign - "$contents/Helpers/wechattweak"
codesign --force --sign - "$app"
codesign --verify --deep --strict "$app"
echo "$app ($version)"
