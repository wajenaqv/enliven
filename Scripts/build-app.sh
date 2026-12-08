#!/bin/sh
# Builds Enliven.app with only the Xcode Command Line Tools: SwiftPM compiles the app, this wraps it
# in a bundle with its Info.plist (so macOS asks for Photos access in Enliven's name) and signs it
# ad hoc.
#   Scripts/build-app.sh            → build/Enliven.app, for this Mac
#   Scripts/build-app.sh --install  → also copies it to /Applications
#   Scripts/build-app.sh --release  → for Apple silicon and Intel, zipped for a GitHub release:
#                                     build/Enliven-<version>.zip and build/enliven-cli-<version>.zip
set -eu
cd "$(dirname "$0")/.."
mode="${1:-}"
version="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' Support/App-Info.plist)"

# Builds a product; for --release, for both architectures joined into one binary. Prints its path.
build() {
    if [ "$mode" = "--release" ]; then
        out="build/universal"
        mkdir -p "$out"
        # Copy each architecture's binary as soon as it's built: depending on the toolchain, both
        # land in the same folder (.build/out/Products/Release with Xcode 26's), so the second
        # build would overwrite the first.
        for arch in arm64 x86_64; do
            swift build -c release --product "$1" --triple "$arch-apple-macosx13.0" >&2
            bin="$(swift build -c release --product "$1" --triple "$arch-apple-macosx13.0" --show-bin-path)"
            cp "$bin/$1" "$out/$1-$arch"
            [ "$(lipo -archs "$out/$1-$arch")" = "$arch" ] || { echo "$1 for $arch came out as $(lipo -archs "$out/$1-$arch")" >&2; exit 1; }
        done
        lipo -create -output "$out/$1" "$out/$1-arm64" "$out/$1-x86_64"
        echo "$out/$1"
    else
        swift build -c release --product "$1" >&2
        echo "$(swift build -c release --show-bin-path)/$1"
    fi
}

app=build/Enliven.app
binary="$(build EnlivenApp)"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$binary" "$app/Contents/MacOS/EnlivenApp"
cp Support/App-Info.plist "$app/Contents/Info.plist"
[ -f Support/AppIcon.icns ] && cp Support/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
printf 'APPL????' > "$app/Contents/PkgInfo"
codesign --force --sign - --timestamp=none "$app"
echo "Built $app ($(lipo -archs "$app/Contents/MacOS/EnlivenApp"))"

case "$mode" in
--install)
    rm -rf /Applications/Enliven.app
    cp -R "$app" /Applications/
    echo "Installed /Applications/Enliven.app"
    ;;
--release)
    rm -f build/Enliven-*.zip build/enliven-cli-*.zip
    # ditto keeps the bundle's signature and extended attributes intact.
    ditto -c -k --keepParent "$app" "build/Enliven-$version.zip"
    cli="$(build enliven)"
    codesign --force --sign - --timestamp=none "$cli"
    rm -rf build/cli && mkdir -p build/cli && cp "$cli" build/cli/enliven
    (cd build/cli && zip -q "../enliven-cli-$version.zip" enliven)
    echo "Zipped build/Enliven-$version.zip and build/enliven-cli-$version.zip"
    ;;
esac
