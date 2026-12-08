#!/bin/sh
# Builds Enliven.app with only the Xcode Command Line Tools: SwiftPM compiles the app, this wraps it
# in a bundle with its Info.plist (so macOS asks for Photos access in Enliven's name) and signs it
# ad hoc so it runs on this Mac.
#   Scripts/build-app.sh            → build/Enliven.app
#   Scripts/build-app.sh --install  → also copies it to /Applications
set -eu
cd "$(dirname "$0")/.."

swift build -c release --product EnlivenApp
bin="$(swift build -c release --show-bin-path)"

app=build/Enliven.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$bin/EnlivenApp" "$app/Contents/MacOS/EnlivenApp"
cp Support/App-Info.plist "$app/Contents/Info.plist"
[ -f Support/AppIcon.icns ] && cp Support/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
printf 'APPL????' > "$app/Contents/PkgInfo"
codesign --force --sign - --timestamp=none "$app"
echo "Built $app"

if [ "${1:-}" = "--install" ]; then
    rm -rf /Applications/Enliven.app
    cp -R "$app" /Applications/
    echo "Installed /Applications/Enliven.app"
fi
