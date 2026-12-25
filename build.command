#!/bin/zsh
set -eu
cd "${0:A:h}"
app="build/FL Presence.app/Contents"
mkdir -p "$app/MacOS" "$app/Resources/Icons" build/AppIcon.iconset
fl=$(find /Applications "$HOME/Applications" -maxdepth 1 -name 'FL Studio*.app' -print 2>/dev/null | sort | tail -1)
if [[ -f "$fl/Contents/Resources/FL/Artwork/Skins/Default/BigFruit.png" ]]; then
  swift Square.swift "$fl/Contents/Resources/FL/Artwork/Skins/Default/BigFruit.png" Icons/windows.png
fi
if [[ -f "$fl/Contents/Resources/FLIcon.icns" ]]; then
  sips -s format png -Z 512 "$fl/Contents/Resources/FLIcon.icns" --out Icons/mac.png >/dev/null
fi
for name in windows mac retro zoom light white; do
  test -f "Icons/$name.png" || { echo "Missing $name.png. Install FL Studio 2026 in Applications."; exit 1; }
  cp "Icons/$name.png" "$app/Resources/Icons/"
done
curl --max-time 12 -fsSL https://www.image-line.com/static/assets/fl-studio-app-icon-512.png -o "$app/Resources/Icons/stock.png" || cp Icons/mac.png "$app/Resources/Icons/stock.png"
for n in 16 32 128 256 512; do
  sips -z $n $n Icons/retro.png --out "build/AppIcon.iconset/icon_${n}x${n}.png" >/dev/null
  sips -z $((2*n)) $((2*n)) Icons/retro.png --out "build/AppIcon.iconset/icon_${n}x${n}@2x.png" >/dev/null
done
iconutil -c icns build/AppIcon.iconset -o "$app/Resources/AppIcon.icns"
cat > "$app/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>FLPresenceSettings</string>
<key>CFBundleName</key><string>FL Presence</string>
<key>CFBundleIdentifier</key><string>local.flpresence.settings</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>1.0.0</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
</dict></plist>
PLIST
export MACOSX_DEPLOYMENT_TARGET=14.0
swiftc -O Preferences.swift Startup.swift Shared.swift -o "$app/MacOS/FLPresenceSettings"
swiftc -O main.swift Shared.swift -o build/Presence
codesign --force --sign - "build/FL Presence.app"
