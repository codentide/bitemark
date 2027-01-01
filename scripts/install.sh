#!/bin/bash
# Installs the last release of Bitemark in Applications, or updates it:
#   curl -fsSL https://raw.githubusercontent.com/codentide/bitemark/main/scripts/install.sh | bash
# To try it: BITEMARK_DMG is a disk image to use instead of the last release, and BITEMARK_DIR a folder
# to install in instead of Applications.
set -euo pipefail

repo="https://github.com/codentide/bitemark"
# Who signs Bitemark. What is downloaded is not installed if somebody else signed it.
signer='identifier "dev.bitemark.app" and certificate leaf = H"7d83ccd43d43884d5275505c66b5f4926da6d428"'
tmp=""
staged=""

stop() {
    echo "Bitemark: $1" >&2
    exit 1
}

clean() {
    if [[ -n "$tmp" ]]; then
        /usr/bin/hdiutil detach -quiet "$tmp/mount" 2>/dev/null || true
        /bin/rm -rf "$tmp"
    fi
    if [[ -n "$staged" ]]; then /bin/rm -rf "$staged"; fi
}

# All of it is a function, so that a script cut halfway through its download does nothing.
main() {
    [[ "$(/usr/bin/uname -s)" == "Darwin" ]] || stop "it is only for macOS."
    [[ "$(/usr/sbin/sysctl -n hw.optional.arm64 2>/dev/null)" == "1" ]] || stop "it needs a Mac with Apple silicon."
    local major
    major="$(/usr/bin/sw_vers -productVersion | /usr/bin/cut -d. -f1)"
    [[ "$major" -ge 15 ]] || stop "it needs macOS 15 or later."

    local folder="${BITEMARK_DIR:-/Applications}"
    if [[ ! -w "$folder" ]]; then
        [[ -z "${BITEMARK_DIR:-}" ]] || stop "it cannot write in $folder."
        # Without an administrator, the Applications of the user.
        folder="$HOME/Applications"
        /bin/mkdir -p "$folder"
    fi
    local app="$folder/Bitemark.app"
    if [[ -e "$app" ]]; then
        local other
        other="$(/usr/bin/plutil -extract CFBundleIdentifier raw "$app/Contents/Info.plist" 2>/dev/null || true)"
        [[ "$other" == "dev.bitemark.app" ]] || stop "$app is another program. Nothing was changed."
        # It may have a capture that is not saved.
        if /usr/bin/pgrep -qf "^$app/Contents/MacOS/bitemark"; then
            stop "it is open. Quit it from its menu, and run this again."
        fi
    fi

    tmp="$(/usr/bin/mktemp -d "${TMPDIR:-/tmp}/bitemark-install.XXXXXX")"
    trap clean EXIT
    local dmg="${BITEMARK_DMG:-}"
    if [[ -z "$dmg" ]]; then
        # The page of the last release leads to the one of its version.
        local page version
        page="$(/usr/bin/curl -fsSLI --proto '=https' -o /dev/null -w '%{url_effective}' "$repo/releases/latest")" \
            || stop "the last release could not be found."
        version="${page##*/v}"
        [[ "$version" =~ ^[0-9]+(\.[0-9]+)*$ ]] || stop "the last release could not be found."
        dmg="$tmp/Bitemark.dmg"
        echo "Downloading Bitemark $version..."
        /usr/bin/curl -fsSL --proto '=https' -o "$dmg" "$repo/releases/download/v$version/Bitemark-$version.dmg" \
            || stop "the download failed."
    fi

    /bin/mkdir "$tmp/mount"
    /usr/bin/hdiutil attach -quiet -nobrowse -readonly -mountpoint "$tmp/mount" "$dmg" || stop "the disk image could not be opened."
    # In the same folder, so that the move below is one step.
    staged="$(/usr/bin/mktemp -d "$folder/.bitemark.XXXXXX")"
    /usr/bin/ditto "$tmp/mount/Bitemark.app" "$staged/Bitemark.app"
    /usr/bin/codesign --verify --strict -R="$signer" "$staged/Bitemark.app" 2>/dev/null \
        || stop "the download is not signed by Bitemark. Nothing was changed."

    if [[ -e "$app" ]]; then /bin/mv "$app" "$staged/old.app"; fi
    if ! /bin/mv "$staged/Bitemark.app" "$app"; then
        if [[ -e "$staged/old.app" ]]; then /bin/mv "$staged/old.app" "$app"; fi
        stop "it could not be installed in $folder."
    fi

    echo "Bitemark is in $folder. Press Shift+Cmd+2 to capture an area."
    echo "macOS asks for the screen recording permission the first time. Bitemark only takes still pictures, and no sound."
    if [[ -z "${BITEMARK_DIR:-}" ]]; then /usr/bin/open "$app"; fi
}

main "$@"
