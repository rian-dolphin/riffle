#!/bin/sh
# Drives the real app with synthetic keys and clicks against test windows of its own. Takes over the Mac for
# about five minutes, so it refuses to start while someone is using it (E2E_ANYWAY=1 overrides) and stops when
# someone does.
#
# Usage: scripts/e2e.sh [CASE...]    cases are listed in pkg/e2e/driver.blood
#
# Needs Accessibility and Screen Recording for the terminal it runs in. Logs go to build/e2e.
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
mkdir -p build
blood build riffle.main --release -o build/riffle
blood build e2e.main --release -o build/e2e-driver
blood build e2e.window.main --release -o build/e2e-window
# One test app is a bundle: only such an app can be opened again or be handed files.
bundle=build/E2E.app/Contents
mkdir -p "$bundle/MacOS"
cp build/e2e-window "$bundle/MacOS/e2e-window"
cat > "$bundle/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>e2e-window</string>
<key>CFBundleIdentifier</key><string>io.github.rian-dolphin.riffle.e2e</string>
<key>CFBundleName</key><string>E2E</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleDocumentTypes</key><array><dict><key>CFBundleTypeRole</key><string>Viewer</string>
<key>LSHandlerRank</key><string>None</string>
<key>LSItemContentTypes</key><array><string>public.plain-text</string></array></dict></array>
</dict></plist>
PLIST
# A socket path may be 103 bytes long at most, so the folder is a short one.
folder=$(mktemp -d /tmp/riffle-e2e.XXXXXX)
status=0
build/e2e-driver "$root/build/riffle" "$root/build/e2e-window" "$folder" "$@" || status=$?
rm -rf build/e2e
cp -R "$folder" build/e2e 2>/dev/null || true
rm -rf "$folder"
exit $status
