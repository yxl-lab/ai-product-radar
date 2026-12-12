#!/bin/bash
# Build the distributable Apple Silicon app with the macOS command-line tools.
set -euo pipefail
cd "$(dirname "$0")/.."

plutil -lint Info.plist
[[ -f Web/index.html ]] || { echo 'Web/index.html is missing.' >&2; exit 1; }

mkdir -p dist
temp="$(mktemp -d "$PWD/dist/.app.XXXXXX")"
trap 'rm -rf "$temp"' EXIT
app="$temp/Relaywatch.app"
files="$app/Contents"
mkdir -p "$files/MacOS" "$files/Resources"

# Keep release products separate from swift run and test builds.
args=(-c release --arch arm64 --scratch-path .build/package-arm64
      -Xswiftc -gnone -Xswiftc -file-prefix-map -Xswiftc "$PWD=/Relaywatch")
swift build "${args[@]}" --product Relaywatch
bin="$(swift build "${args[@]}" --show-bin-path)/Relaywatch"
install -m 755 "$bin" "$files/MacOS/Relaywatch"
lipo "$files/MacOS/Relaywatch" -verify_arch arm64
cp Info.plist "$files/"
ditto --norsrc Web "$files/Resources/Web"
find "$files/Resources/Web" -name .DS_Store -delete

swift scripts/icon.swift "$temp/AppIcon.iconset"
iconutil -c icns "$temp/AppIcon.iconset" -o "$files/Resources/AppIcon.icns"

# Ad-hoc signing checks integrity locally. It does not provide notarization.
codesign --force --sign - --timestamp=none "$app"
codesign --verify --strict --verbose=2 "$app"

# Move aside any previous build only after the new one passes verification.
if [[ -e dist/Relaywatch.app ]]; then
    mv dist/Relaywatch.app "$temp/previous.app"
fi
mv "$app" dist/Relaywatch.app
printf 'Built %s/dist/Relaywatch.app (arm64)\n' "$PWD"
