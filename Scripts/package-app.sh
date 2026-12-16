#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

configuration=(--configuration release --arch arm64 --arch x86_64)
swift build "${configuration[@]}"
binary_dir="$(swift build "${configuration[@]}" --show-bin-path)"

app="dist/TinySeasons.app"
mkdir -p "$app/Contents/MacOS"
install -m 755 "$binary_dir/TinySeasons" "$app/Contents/MacOS/TinySeasons"
install -m 644 Packaging/Info.plist "$app/Contents/Info.plist"

/usr/bin/plutil -lint "$app/Contents/Info.plist"
/usr/bin/lipo -verify_arch arm64 x86_64 "$app/Contents/MacOS/TinySeasons"
/usr/bin/ditto -c -k --keepParent "$app" dist/TinySeasons-macOS.zip
