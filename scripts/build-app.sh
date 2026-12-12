#!/bin/bash
# Build the distributable Apple Silicon app with the macOS command-line tools.
set -euo pipefail
cd "$(dirname "$0")/.."

plutil -lint Info.plist
[[ -f Web/index.html ]] || { echo 'Web/index.html is missing.' >&2; exit 1; }

mkdir -p dist
temp="$(mktemp -d "$PWD/dist/.app.XXXXXX")"
trap 'rm -rf "$temp"' EXIT
bundle="AI Product Radar.app"
app="$temp/$bundle"
files="$app/Contents"
mkdir -p "$files/MacOS" "$files/Resources"

# Keep release products separate from swift run and test builds.
args=(-c release --arch arm64 --scratch-path .build/package-arm64
      -Xswiftc -gnone -Xswiftc -file-prefix-map -Xswiftc "$PWD=/AIProductRadar")
swift build "${args[@]}" --product AIProductRadar
bin="$(swift build "${args[@]}" --show-bin-path)/AIProductRadar"
install -m 755 "$bin" "$files/MacOS/AIProductRadar"
lipo "$files/MacOS/AIProductRadar" -verify_arch arm64
cp Info.plist "$files/"
for locale in en zh-Hans; do
    mkdir -p "$files/Resources/$locale.lproj"
    cp "Resources/$locale.lproj/InfoPlist.strings" "$files/Resources/$locale.lproj/"
done
ditto --norsrc Web "$files/Resources/Web"
find "$files/Resources/Web" -name .DS_Store -delete

swift scripts/icon.swift "$temp/AppIcon.iconset"
iconutil -c icns "$temp/AppIcon.iconset" -o "$files/Resources/AppIcon.icns"

# Ad-hoc signing checks integrity locally. It does not provide notarization.
codesign --force --sign - --timestamp=none "$app"
codesign --verify --strict --verbose=2 "$app"

# Move aside any previous build only after the new one passes verification.
if [[ -e "dist/$bundle" ]]; then
    mv "dist/$bundle" "$temp/previous.app"
fi
mv "$app" "dist/$bundle"
printf 'Built %s (arm64)\n' "$PWD/dist/$bundle"
