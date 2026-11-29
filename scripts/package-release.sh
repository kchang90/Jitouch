#!/bin/bash
# Builds and verifies the ZIP and drag-to-install disk image for a release.

set -euo pipefail

repo_root="$(cd "$(dirname "$0")/.." && pwd)"
build_root="${BUILD_DIR:-$repo_root/build}"
app="$build_root/Jitouch Modern.app"

BUILD_DIR="$build_root" "$repo_root/scripts/build-clt.sh" all

version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$app/Contents/Info.plist")"
archive="$build_root/Jitouch-Modern-$version-arm64-app.zip"
rm -f "$archive"
# ditto keeps the code signature and bundle metadata intact.
ditto -c -k --sequesterRsrc --keepParent "$app" "$archive"

stage="$(mktemp -d "${TMPDIR:-/tmp}/jitouch-release.XXXXXX")"
trap 'rm -rf "$stage"' EXIT
ditto -x -k "$archive" "$stage/disk"
ln -s /Applications "$stage/disk/Applications"
codesign --verify --deep --strict "$stage/disk/Jitouch Modern.app"
image="$build_root/Jitouch-Modern-$version-arm64.dmg"
hdiutil create -quiet -format UDZO -fs HFS+ -volname "Jitouch Modern $version" \
    -srcfolder "$stage/disk" "$stage/installer.dmg"
mv -f "$stage/installer.dmg" "$image"
shasum -a 256 "$archive" "$image"
