#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mode="${1:-run}"
bundle="de.levin.MacScreen"
app="$PWD/dist/Mac Screen.app"
# Quit through AppKit so the original display curves are restored.
if pgrep -x 'Mac Screen' >/dev/null; then
    swift -e 'import AppKit
    for app in NSRunningApplication.runningApplications(withBundleIdentifier: "de.levin.MacScreen") {
        app.terminate()
    }'
    for i in {1..50}; do pgrep -x 'Mac Screen' >/dev/null || break; sleep .1; done
    if pgrep -x 'Mac Screen' >/dev/null; then echo 'Mac Screen läuft noch.' >&2; exit 1; fi
fi
xcodebuild -quiet -project MacScreen.xcodeproj -scheme MacScreen -configuration Release \
  -derivedDataPath .build -destination "platform=macOS,arch=$(uname -m)" build
mkdir -p dist
ditto ".build/Build/Products/Release/Mac Screen.app" "$app"
case "$mode" in
  run) open -n "$app" ;;
  --verify) open -n "$app"; sleep 1; pgrep -x 'Mac Screen' ;;
  --debug) lldb -- "$app/Contents/MacOS/Mac Screen" ;;
  --logs) open -n "$app"; /usr/bin/log stream --info --predicate 'process == "Mac Screen"' ;;
  --telemetry) open -n "$app"; /usr/bin/log stream --info --predicate "subsystem == \"$bundle\"" ;;
  *) echo "usage: $0 [run|--verify|--debug|--logs|--telemetry]" >&2; exit 2 ;;
esac
