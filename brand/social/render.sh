#!/usr/bin/env bash
# Makes the images to share, without opening a window:
#   brand/social/render.sh                                        all of them, and the one of the landing
#   brand/social/render.sh "art=mouth&size=wide&title=New|release" out.png     one, with other words
# The options are explained in card.html. CHROME is another browser to use.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
chrome="${CHROME:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}"
temp="$(mktemp -d)"; trap 'rm -rf "$temp"' EXIT

shoot() { # options file
    local box=1200,630
    case "$1" in *size=wide*) box=1600,900;; *size=square*) box=1200,1200;; *size=tall*) box=1080,1350;; esac
    local query="${1// /%20}"; query="${query//|/%7C}"
    rm -f "$2"
    "$chrome" --headless=new --hide-scrollbars --allow-file-access-from-files --virtual-time-budget=3000 --force-device-scale-factor=1 \
        --window-size="$box" --user-data-dir="$temp/$(basename "$2")" --screenshot="$2" "file://$here/card.html?$query" >/dev/null 2>&1 || true
    [[ -s "$2" ]] || { echo "Could not make $2" >&2; exit 1; }
    echo "$2"
}

if [[ $# -gt 0 ]]; then shoot "$1" "${2:?name of the file}"; exit; fi
jobs=()
for lang in en es; do for art in window mouth; do for size in link wide square tall; do
    shoot "art=$art&size=$size&lang=$lang" "$here/$art-$size-$lang.png" & jobs+=($!)
done; done; for job in "${jobs[@]}"; do wait "$job"; done; jobs=(); done
cp "$here/window-link-en.png" "$here/../../site/share.png"
