#!/bin/bash
# Makes build/Bitemark.app and signs it.
set -euo pipefail

identity="Bitemark Local"
root="$(cd "$(/usr/bin/dirname "$0")/.." && pwd -P)"
app="$root/build/Bitemark.app"
export PATH="$HOME/.blood/bin:$PATH"

# Inside build/, so that the final move stays on one disk.
/bin/mkdir -p "$root/build"
tmp="$(/usr/bin/mktemp -d "$root/build/.app.XXXXXX")"
trap '/bin/rm -rf "$tmp"' EXIT

new="$tmp/Bitemark.app"
contents="$new/Contents"
resources="$contents/Resources"
/bin/mkdir -p "$contents/MacOS" "$resources/fonts"

cd "$root"
blood build --release -o "$tmp/bitemark"

# -X leaves extended attributes behind: codesign rejects some of them.
/bin/cp -X "$tmp/bitemark" "$contents/MacOS/bitemark"
/bin/cp -X assets/fonts/JetBrainsMono-Regular.ttf assets/fonts/JetBrainsMono-Bold.ttf \
    assets/fonts/OFL.txt "$resources/fonts/"
/bin/cp -X assets/app/icon.icns "$resources/icon.icns"
/bin/cp -X assets/icons/LICENSE "$resources/icons-LICENSE"
/bin/cp -X assets/app/Info.plist "$contents/Info.plist"

identities="$(/usr/bin/security find-identity -p codesigning)"
if [[ "$identities" == *"\"$identity\""* ]]; then
    sign="$identity"
    signed="signed with the certificate \"$identity\""
else
    sign="-"
    signed="signed ad hoc (no \"$identity\" certificate, see scripts/certificate.sh): macOS may ask for the screen permission again after each build"
fi
/usr/bin/codesign --force --options runtime --sign "$sign" "$new"
/usr/bin/codesign --verify --strict "$new"

if [[ -e "$app" ]]; then
    /bin/mv "$app" "$tmp/old.app"
fi
if ! /bin/mv "$new" "$app"; then
    if [[ -e "$tmp/old.app" ]]; then
        /bin/mv "$tmp/old.app" "$app"
    fi
    exit 1
fi

echo "$app"
echo "$signed"
