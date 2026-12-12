#!/bin/bash
# Assemble and validate a drag-to-Applications disk image without automating Finder.
set -euo pipefail
cd "$(dirname "$0")/.."
scripts/build-app.sh

image="AI-Product-Radar-macOS-arm64.dmg"
temp="$(mktemp -d "$PWD/dist/.dmg.XXXXXX")"
volume="$temp/volume"
mounted=false
cleanup() {
    # Never remove a directory with an attached volume.
    if "$mounted"; then hdiutil detach "$volume" -quiet || return; fi
    rm -rf "$temp"
}
trap cleanup EXIT

mkdir "$temp/contents" "$volume"
ditto "dist/AI Product Radar.app" "$temp/contents/AI Product Radar.app"
ln -s /Applications "$temp/contents/Applications"
cp "dist/AI Product Radar.app/Contents/Resources/AppIcon.icns" "$temp/contents/.VolumeIcon.icns"
SetFile -a C "$temp/contents"
hdiutil create -quiet -fs HFS+ -volname "AI Product Radar" -srcfolder "$temp/contents" \
    -format UDZO "$temp/$image"
hdiutil verify -quiet "$temp/$image"

# Verify the copy a user will actually receive, not only the staging folder.
hdiutil attach -quiet -readonly -nobrowse -noautoopen -mountpoint "$volume" "$temp/$image"
mounted=true
codesign --verify --strict --verbose=2 "$volume/AI Product Radar.app"
test -s "$volume/AI Product Radar.app/Contents/Resources/Web/index.html"
test "$(readlink "$volume/Applications")" = /Applications
hdiutil detach -quiet "$volume"
mounted=false

(
    cd "$temp"
    shasum -a 256 "$image" > "$image.sha256"
    shasum -a 256 -c "$image.sha256"
)
mv "$temp/$image" "$temp/$image.sha256" dist/
printf 'Created dist/%s and dist/%s.sha256\n' "$image" "$image"
