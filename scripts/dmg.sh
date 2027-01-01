#!/bin/bash
# Makes build/Bitemark-<version>.dmg with the app that scripts/app.sh left in build/. Needs uv.
set -euo pipefail

root="$(cd "$(/usr/bin/dirname "$0")/.." && pwd -P)"
app="$root/build/Bitemark.app"

if [[ ! -d "$app" ]]; then
    echo "There is no $app: run scripts/app.sh first." >&2
    exit 1
fi
/usr/bin/codesign --verify --strict "$app"

version="$(/usr/bin/plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")"
dmg="$root/build/Bitemark-$version.dmg"

# Inside build/, so that the final move stays on one disk.
tmp="$(/usr/bin/mktemp -d "$root/build/.dmg.XXXXXX")"
trap '/bin/rm -rf "$tmp"' EXIT

# It writes the look of the window itself, so Finder is not asked and there is no permission to give.
uv run --quiet --no-project --with dmgbuild==2.0.0 --with ds-store==1.3.4 --with mac-alias==2.2.4 \
    dmgbuild -s "$root/scripts/dmg.py" -D "root=$root" "Bitemark" "$tmp/Bitemark.dmg"
/usr/bin/hdiutil verify -quiet "$tmp/Bitemark.dmg"
# The app inside, as it will be downloaded.
/bin/mkdir "$tmp/mount"
/usr/bin/hdiutil attach -quiet -nobrowse -readonly -mountpoint "$tmp/mount" "$tmp/Bitemark.dmg"
signed=0
/usr/bin/codesign --verify --strict "$tmp/mount/Bitemark.app" || signed=$?
/usr/bin/hdiutil detach -quiet "$tmp/mount"
if [[ "$signed" != 0 ]]; then exit 1; fi
/bin/mv -f "$tmp/Bitemark.dmg" "$dmg"

echo "$dmg"
