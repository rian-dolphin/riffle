#!/bin/sh
# Builds the riffle binary (unless --binary is given) and wraps it in "dist/Riffle.app".
#
# Usage: scripts/bundle.sh [--binary PATH] [--out DIR] [--reset-permissions]
#   --binary PATH  use this executable instead of building riffle.main
#   --out DIR      output directory (default: dist/ in the repo)
#   --reset-permissions
#                  forget what macOS allowed earlier builds of this app (and only this app)
#
# Environment:
#   SIGN_IDENTITY  codesign identity name (default "-", ad hoc). See scripts/signing-identity.sh.
#
# Ad hoc signing gives the app a new identity on every build, so macOS asks again for
# Accessibility and Screen Recording after each rebuild. A stable identity avoids that.
# Until the old answers are reset, System Settings shows the switches on although they don't apply.
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
binary=""
out="$root/dist"
reset=no

usage() {
	sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'
	exit "${1:-0}"
}

while [ $# -gt 0 ]; do
	case "$1" in
		--binary) [ $# -ge 2 ] || usage 2; binary=$2; shift 2 ;;
		--out) [ $# -ge 2 ] || usage 2; out=$2; shift 2 ;;
		--reset-permissions) reset=yes; shift ;;
		-h|--help) usage 0 ;;
		*) echo "bundle.sh: unknown argument: $1" >&2; usage 2 ;;
	esac
done

version=$(tr -d '[:space:]' < "$root/resources/VERSION")
identity=${SIGN_IDENTITY:--}
app="$out/Riffle.app"

if [ -z "$binary" ]; then
	command -v blood >/dev/null 2>&1 || { echo "bundle.sh: blood not found on PATH (need Blood 0.0.23)" >&2; exit 1; }
	binary="$root/build/riffle"
	mkdir -p "$root/build"
	echo "building riffle.main (release) -> $binary"
	(cd "$root" && blood build riffle.main --release -o "$binary")
fi
[ -x "$binary" ] || { echo "bundle.sh: not an executable: $binary" >&2; exit 1; }

said=$("$binary" version)
[ "$said" = "riffle $version" ] || { echo "bundle.sh: resources/VERSION is $version but the binary says: $said" >&2; exit 1; }

# Only this app's bundle path is removed; nothing else in the output directory is touched.
rm -rf "$app"
contents="$app/Contents"
mkdir -p "$contents/MacOS" "$contents/Resources"

cp "$binary" "$contents/MacOS/riffle"
chmod 755 "$contents/MacOS/riffle"
sed "s/__VERSION__/$version/g" "$root/resources/Info.plist.in" > "$contents/Info.plist"
printf 'APPL????' > "$contents/PkgInfo"
cp "$root/resources/AppIcon.icns" "$contents/Resources/AppIcon.icns"
cp "$root/LICENSE.md" "$contents/Resources/LICENSE"
cp "$root/resources/THIRD-PARTY-NOTICES.txt" "$contents/Resources/THIRD-PARTY-NOTICES.txt"

codesign --force --sign "$identity" "$app"

plutil -lint "$contents/Info.plist"
codesign --verify --strict --verbose=2 "$app"

echo "built $app (version $version, signed with: $identity)"
if [ "$reset" = yes ]; then
	tccutil reset Accessibility io.github.rian-dolphin.riffle
	tccutil reset ScreenCapture io.github.rian-dolphin.riffle
elif [ "$identity" = "-" ]; then
	echo "note: ad hoc signature. Permissions given to an earlier build don't apply to this one, though System"
	echo "      Settings still shows them on. Build with --reset-permissions to clear them, or run"
	echo "      scripts/signing-identity.sh for an identity that keeps them."
fi
