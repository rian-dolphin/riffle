#!/bin/sh
# Drives the real app with synthetic keys against test windows of its own. Takes over the keyboard for a
# minute or two, so it refuses to start while someone is using the Mac (E2E_ANYWAY=1 overrides).
#
# Usage: scripts/e2e.sh [CASE...]    cases are listed in pkg/e2e/driver.blood
#
# Needs Accessibility and Screen Recording for the terminal it runs in. Logs go to build/e2e.
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
mkdir -p build
blood build alttab.main --release -o build/alttab
blood build e2e.main --release -o build/e2e-driver
blood build e2e.window.main --release -o build/e2e-window
# A socket path may be 103 bytes long at most, so the folder is a short one.
folder=$(mktemp -d /tmp/alttab-e2e.XXXXXX)
status=0
build/e2e-driver "$root/build/alttab" "$root/build/e2e-window" "$folder" "$@" || status=$?
rm -rf build/e2e
cp -R "$folder" build/e2e 2>/dev/null || true
rm -rf "$folder"
exit $status
