#!/usr/bin/env bash
# Package the tested binaries without modifying the running development app.
set -euo pipefail
cd "$(dirname "$0")/.."
tag=${1:?expected a version tag}
info=$(bash scripts/release-version.sh "$tag")
version=$(printf '%s\n' "$info" | sed -n 's/^version=//p')
out="build/releases/$tag"
mkdir -p "$out"
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT

# Keep filenames stable when GitHub normalizes special characters in asset names.
asset_version=${tag//+/_}
dmg="Pulse-$asset_version-macos-arm64.dmg"
cli="pulse-$asset_version-macos-arm64"
app="$stage/Pulse.app"
ditto build/Pulse.app "$app"
ln -s /Applications "$stage/Applications"
plist="$app/Contents/Info.plist"
plutil -replace CFBundleShortVersionString -string "$version" "$plist"
plutil -replace CFBundleVersion -string "${GITHUB_RUN_NUMBER:-1}" "$plist"
codesign --force --sign - "$app"
codesign --verify --deep --strict "$app"
lipo -verify_arch arm64 "$app/Contents/MacOS/Pulse"

install -m 755 build/pulse "$out/$cli"
lipo -verify_arch arm64 "$out/$cli"
codesign --verify --strict "$out/$cli"
"$out/$cli" --help | grep -q Pomodoro

hdiutil create -ov -volname Pulse -srcfolder "$stage" -fs HFS+ -format UDZO "$out/$dmg"
hdiutil verify "$out/$dmg"
(
    cd "$out"
    shasum -a 256 "$dmg" "$cli" > SHA256SUMS.txt
    shasum -a 256 -c SHA256SUMS.txt
)
