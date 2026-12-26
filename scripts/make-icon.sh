#!/bin/sh
# Regenerates resources/AppIcon.iconset (PNGs) and resources/AppIcon.icns.
# Only needed when the artwork changes; bundle.sh uses the committed .icns.
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
res="$root/resources"
swift "$root/scripts/make-icon.swift" "$res/AppIcon.iconset"
iconutil -c icns "$res/AppIcon.iconset" -o "$res/AppIcon.icns"
echo "wrote $res/AppIcon.icns"
