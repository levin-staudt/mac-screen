#!/bin/bash
# Build the universal, ad-hoc signed ZIP without restarting an installed copy.
set -euo pipefail
cd "$(dirname "$0")/.."
case "${1:-}" in
    ""|--signed) ;;
    *) echo "usage: $0 [--signed]" >&2; exit 2 ;;
esac
build="$PWD/.build/distribution"
app="$build/Build/Products/Release/Mac Screen.app"
xcodebuild -quiet -project MacScreen.xcodeproj -scheme MacScreen -configuration Release \
  -derivedDataPath "$build" -destination 'generic/platform=macOS' \
  ARCHS='arm64 x86_64' ONLY_ACTIVE_ARCH=NO build
for arch in arm64 x86_64; do
    lipo "$app/Contents/MacOS/Mac Screen" -verify_arch "$arch"
done
codesign --verify --deep --strict "$app"
mkdir -p dist
# Never pair a new archive with the previous release signature.
rm -f dist/Mac-Screen.zip.sig
ditto -c -k --norsrc --keepParent "$app" dist/Mac-Screen.zip
cd dist
shasum -a 256 Mac-Screen.zip > Mac-Screen.zip.sha256
cat Mac-Screen.zip.sha256
if [[ "${1:-}" == --signed ]]; then
    cd ..
    swift script/sign-update.swift
fi
