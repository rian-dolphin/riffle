#!/bin/sh
# Builds Riffle-<version>.zip and Riffle-<version>.zip.sha256 from the committed state of this checkout, and
# checks them. It doesn't publish, tag, install or launch anything, and leaves permissions alone.
#
# Usage: scripts/release.sh [--out DIR]
#   --out DIR  output directory (default: dist/release/ in the repo)
#
# The signature is always ad hoc: the README's download instructions depend on that.
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
out="$root/dist/release"

usage() {
	sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//'
	exit "${1:-0}"
}
fail() {
	echo "release.sh: $1" >&2
	exit 1
}

while [ $# -gt 0 ]; do
	case "$1" in
		--out) [ $# -ge 2 ] || usage 2; out=$2; shift 2 ;;
		-h|--help) usage 0 ;;
		*) echo "release.sh: unknown argument: $1" >&2; usage 2 ;;
	esac
done

changes=$(git -C "$root" status --porcelain)
[ -z "$changes" ] || fail "the checkout has uncommitted or untracked files"
commit=$(git -C "$root" rev-parse HEAD)

tmp=$(mktemp -d "${TMPDIR:-/tmp}/riffle-release.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
trap 'exit 1' HUP INT TERM

# A fresh copy of the commit, so nothing ignored or left over from an earlier build can get in.
mkdir "$tmp/source" "$tmp/unzipped"
git -C "$root" archive -o "$tmp/source.tar" "$commit"
tar -xf "$tmp/source.tar" -C "$tmp/source"
SIGN_IDENTITY=- "$tmp/source/scripts/bundle.sh" --out "$tmp/bundle"

version=$(tr -d '[:space:]' < "$tmp/source/resources/VERSION")
zip="Riffle-$version.zip"

# The signature is in the files, not in extended attributes. Leaving those out keeps "._" files out of the zip.
ditto -c -k --keepParent --norsrc --noextattr --noacl "$tmp/bundle/Riffle.app" "$tmp/$zip"

# Everything below looks at what a user gets: the app as it comes out of the zip.
ditto -x -k "$tmp/$zip" "$tmp/unzipped"
app="$tmp/unzipped/Riffle.app"
binary="$app/Contents/MacOS/riffle"
plist="$app/Contents/Info.plist"

[ "$(ls -A "$tmp/unzipped")" = Riffle.app ] || fail "the zip holds more than Riffle.app"
diff -r "$tmp/bundle/Riffle.app" "$app" || fail "the app changed in the zip"

codesign --verify --deep --strict "$app" || fail "the signature doesn't verify"
signature=$(codesign -dv "$app" 2>&1)
case "$signature" in *"Signature=adhoc"*) ;; *) fail "the signature is not ad hoc" ;; esac

for key in CFBundleShortVersionString CFBundleVersion; do
	found=$(plutil -extract "$key" raw "$plist")
	[ "$found" = "$version" ] || fail "$key is $found, not $version"
done
said=$("$binary" version)
[ "$said" = "riffle $version" ] || fail "the binary says: $said"

archs=$(lipo -archs "$binary")
[ "$archs" = arm64 ] || fail "built for $archs, not arm64"

minimum=$(plutil -extract LSMinimumSystemVersion raw "$plist")
built_for=$(otool -l "$binary" | awk '$1 == "minos" { print $2 }')
[ "$built_for" = "$minimum" ] || fail "the binary needs macOS $built_for but Info.plist says $minimum"
grep -q "macOS ${minimum%.0} or later" "$tmp/source/README.md" || fail "README.md doesn't say macOS ${minimum%.0} or later"

cmp "$tmp/source/LICENSE.md" "$app/Contents/Resources/LICENSE" || fail "LICENSE is missing or different"
cmp "$tmp/source/resources/THIRD-PARTY-NOTICES.txt" "$app/Contents/Resources/THIRD-PARTY-NOTICES.txt" ||
	fail "THIRD-PARTY-NOTICES.txt is missing or different"

# Nothing about the person or machine that built it: email addresses, home folders, temporary folders.
private='[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}|/Users/[A-Za-z0-9]|/private/(tmp|var)/|/var/folders/'
find "$app" -type f > "$tmp/files"
while IFS= read -r file; do
	strings -a "$file" > "$tmp/strings"
	if grep -E "$private" "$tmp/strings" || grep -F -e "$tmp" -e "$root" -e "$HOME" "$tmp/strings"; then
		fail "private data in ${file#"$tmp/unzipped/"} (above)"
	fi
done < "$tmp/files"

mkdir -p "$out"
out=$(cd "$out" && pwd)
mv -f "$tmp/$zip" "$out/$zip"
(cd "$out" && shasum -a 256 "$zip" > "$zip.sha256" && shasum -a 256 -c "$zip.sha256")

echo
echo "Riffle $version from commit $commit"
echo "macOS $minimum or later, $archs, ad hoc signature, not notarized; all checks passed"
echo "$out/$zip ($(stat -f %z "$out/$zip") bytes)"
cat "$out/$zip.sha256"
