#!/bin/sh
# Downloads Pinky's iOS developer disk image from the third-party mirror
# (github.com/doronz88/DeveloperDiskImage, pinned commit), verifies every
# file against the size and SHA-256 that Pinky pins in
# internal/driver/ios/mirror.go, and assembles it where Pinky looks for it.
#
# Use this when Pinky offers the mirror download but you cannot click, or
# when you want the same step from a terminal. Pinky itself does exactly
# this when you click Download in Add phone.
#
# Usage:
#   scripts/local/install-ddi-mirror.sh [target-data-dir]
#
#   target-data-dir defaults to ~/Library/Application Support/Pinky on
#   macOS, %LOCALAPPDATA%\Pinky on Windows (Git Bash / WSL), and
#   ~/.local/share/pinky on Linux.
#
# The image is Apple's software copied by a third party; Pinky hosts and
# ships none of it.

set -eu

BASE="https://raw.githubusercontent.com/doronz88/DeveloperDiskImage/e2aaeac89ca8fa56c2fa1f144d182994e07a525b/PersonalizedImages"
BUILD="27A5228h"
COMMIT="e2aaeac89ca8fa56c2fa1f144d182994e07a525b"

case "$(uname -s)" in
  Darwin) DEFAULT_DIR="$HOME/Library/Application Support/Pinky" ;;
  MINGW*|MSYS*|CYGWIN*) DEFAULT_DIR="${LOCALAPPDATA:-$HOME/AppData/Local}/Pinky" ;;
  *) DEFAULT_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/pinky" ;;
esac

DATA_DIR="${1:-$DEFAULT_DIR}"
DEST="$DATA_DIR/DeveloperDiskImages/iOS_DDI-mirror"
TMP="$DATA_DIR/DeveloperDiskImages/.download-$$"

mkdir -p "$TMP/Restore/Firmware"
trap 'rm -rf "$TMP"' EXIT INT TERM

fetch() { # from to size sha
  from="$1"; to="$2"; size="$3"; sha="$4"
  curl -fsSL --retry 3 --max-time 180 -o "$TMP/Restore/$to" "$BASE/$from"
  got_size=$(wc -c < "$TMP/Restore/$to" | tr -d ' ')
  got_sha=$(shasum -a 256 "$TMP/Restore/$to" | cut -d' ' -f1)
  if [ "$got_size" != "$size" ] || [ "$got_sha" != "$sha" ]; then
    echo "MISMATCH $to (size $got_size vs $size, sha $got_sha vs $sha)" >&2
    exit 1
  fi
  echo "ok  $to ($got_size bytes)"
}

fetch Xcode_iOS_DDI_Cryptex/BuildManifest.plist BuildManifest.plist \
  804946 27385d7582b03b36bb3104e22b520aee0c47d72fecb4e8ecfe12ef5d966c7012
fetch Xcode_iOS_DDI_Cryptex/Image.dmg Image.dmg \
  15895040 873097f695a8b9734e2abc54f795a8874d40ff6fd11208ecb01ef29534c7c176
fetch Xcode_iOS_DDI_Cryptex/Image.dmg.cryptex_info Image.dmg.cryptex_info \
  430 edf49aef55aacc063d4d7be05b713bb545ce2993b3f62bcc15eccd75e610ee6c
fetch Xcode_iOS_DDI_Cryptex/Image.dmg.root_hash Image.dmg.root_hash \
  229 3543fad2805b88119695c417e12679380b3b5a2742994bbcc839c8e2de5d7302
fetch Xcode_iOS_DDI_Cryptex/Image.dmg.trustcache Image.dmg.trustcache \
  1895 f7f21986074eee03a215aca16ecfc78d6bf183600d8a0d2fb691f9896782e6f0
fetch Xcode_iOS_DDI_Personalized/Image.dmg 022-22070-072.dmg \
  15733248 05fd807da5e19f030fa4941f24800c965c6c77982ab572dd5d1ef778fb69f9ca
fetch Xcode_iOS_DDI_Personalized/Image.dmg.trustcache Firmware/022-22070-072.dmg.trustcache \
  1895 36af60889ff5a737874a26daeb8e1a0139ebfebec6ec2e4d8f6a3c1bf1dce35c

cat > "$TMP/version.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>ProductBuildVersion</key>
	<string>$BUILD</string>
	<key>Source</key>
	<string>https://github.com/doronz88/DeveloperDiskImage</string>
	<key>SourceCommit</key>
	<string>$COMMIT</string>
</dict>
</plist>
PLIST

rm -rf "$DEST"
mv "$TMP" "$DEST"
trap - EXIT INT TERM

echo
echo "installed: $DEST"
echo "Restart Pinky (or wait ~30s) so it looks at the image again."
echo "Keep the iPhone unlocked while it mounts: a locked phone mounts nothing."
