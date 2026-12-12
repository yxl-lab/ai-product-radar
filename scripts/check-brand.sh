#!/bin/bash
# Verify the distribution, including user-visible names and the legacy upgrade key.
set -euo pipefail
cd "$(dirname "$0")/.."
app="dist/AI Product Radar.app/Contents"
bundle="$app/Info.plist"
resources="$app/Resources"
for locale in en zh-Hans; do
    plutil -lint "$resources/$locale.lproj/InfoPlist.strings"
done
[[ "$(plutil -extract CFBundleIdentifier raw "$bundle")" == io.github.yxl-lab.Relaywatch ]]
[[ "$(plutil -extract CFBundleDisplayName raw "$bundle")" == 'AI Product Radar' ]]
[[ "$(plutil -extract CFBundleExecutable raw "$bundle")" == AIProductRadar ]]
test -x "$app/MacOS/AIProductRadar"
test -s "$resources/AppIcon.icns"
test -s "$resources/Web/index.html"
cmp Web/brand.png "$resources/Web/brand.png"
grep -q "AI Product Radar" "$resources/Web/index.html"
version="$(plutil -extract CFBundleShortVersionString raw "$bundle")"
test -s "releases/v$version.md"
for asset in app-en app-zh social-en social-zh banner-en banner-zh icon icon-small og; do
    test -s "docs/assets/$asset.png"
done
for file in README.md README.zh-CN.md docs/index.html; do
    grep -Fq "github.com/yxl-lab/ai-product-radar/releases/latest/download/AI-Product-Radar-macOS-arm64.dmg" "$file"
done
if grep -inE '观澜|yxl-lab(/|\.github\.io/)Relaywatch|Relaywatch-macOS' docs/index.html docs/site.js Web/index.html Web/monitor.js Web/brief.js; then
    echo "Stale public branding" >&2
    exit 1
fi
echo "Verified AI Product Radar $version"
