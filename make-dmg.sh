#!/bin/bash
# =============================================================================
#  Make SafeSweep-<version>.dmg, the file you upload to Gumroad.
#  Run it ON YOUR MAC, from this folder, in Terminal:   bash make-dmg.sh
#
#  What it does (and nothing else):
#   1. Builds the SafeSweep app with make-app.sh (this needs Apple's free
#      Command Line Tools: make-app.sh tells you how to get them).
#   2. Puts it in a disk image with a shortcut to Applications and a
#      "Read Me First.txt" for your buyers (the text comes from dmg-read-me.txt
#      in this folder: edit that file to change it).
#   3. Saves it as dist/SafeSweep-<version>.dmg in this folder.
#  It installs nothing, needs no password and deletes none of your files.
#  If dist/ already has a .dmg with the same name, the old one goes to the Trash.
#
#  Your own app icon (optional): save a square 1024 x 1024 PNG as  icon.png
#  in this folder (or a ready-made icon.icns). This script does the rest.
# =============================================================================
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
SRC="$HERE/safesweep"
NOTE="$HERE/dmg-read-me.txt"
DIST="$HERE/dist"

say() { printf '%s\n' "$*"; }
fail() { say "$*"; exit 1; }

[ "$(uname -s)" = "Darwin" ] || fail "This must run on a Mac (it uses Mac-only tools). Nothing was made."
[ "$(id -u)" != "0" ] || fail "Please run this as yourself (without sudo):  bash make-dmg.sh"
[ -f "$SRC" ] || fail "Can't find the 'safesweep' file next to make-dmg.sh. Please run this from the SafeSweep folder."
[ -f "$NOTE" ] || fail "Can't find 'dmg-read-me.txt' next to make-dmg.sh. Nothing was made."
[ -f "$HERE/make-app.sh" ] || fail "Can't find 'make-app.sh' next to make-dmg.sh. Nothing was made."
/bin/bash -n "$SRC" || fail "The 'safesweep' file has a mistake in it (syntax check failed). Nothing was made."
for t in hdiutil sed; do
    command -v "$t" > /dev/null 2>&1 || fail "The Mac tool '$t' is missing. Nothing was made."
done
VERSION=$(sed -n 's/^SS_VERSION="\(.*\)"/\1/p' "$SRC" | head -n 1)
[ -n "$VERSION" ] || fail "Can't read the version number from the 'safesweep' file. Nothing was made."
NAME="SafeSweep-$VERSION.dmg"
OUT="$DIST/$NAME"

# A private work folder. Only this folder is cleared at the end.
WORK=$(mktemp -d "${TMPDIR:-/tmp}/safesweep-dmg.XXXXXX") || fail "Could not make a work folder. Nothing was made."
cleanup() { case "$WORK" in */safesweep-dmg.*) rm -rf "$WORK" ;; esac; }
trap cleanup EXIT
STAGE="$WORK/SafeSweep"
APP="$STAGE/SafeSweep.app"
mkdir -p "$STAGE" || fail "Could not make a work folder. Nothing was made."

say ""
say "Making $NAME"
say "------------------------------"

# 1. The app (the SafeSweep window), built by make-app.sh into the work folder
if ! LINE=$(/bin/bash "$HERE/make-app.sh" --out "$STAGE" --quiet); then
    printf '%s\n' "$LINE"
    fail "Could not build the app. Nothing was made."
fi
[ -d "$APP" ] || fail "Could not build the app. Nothing was made."
say "1. $LINE"

# 2. What buyers see when they open the .dmg
ln -s /Applications "$STAGE/Applications" || fail "Could not add the Applications shortcut. Nothing was made."
sed "s/{{VERSION}}/$VERSION/g" "$NOTE" > "$STAGE/Read Me First.txt" || fail "Could not add Read Me First.txt. Nothing was made."
say "2. Added the Applications shortcut and \"Read Me First.txt\""

# 3. The disk image
mkdir -p "$DIST" || fail "Could not make the 'dist' folder. Nothing was made."
if [ -e "$OUT" ]; then
    OLD="$HOME/.Trash/SafeSweep-$VERSION (old $(date '+%Y-%m-%d %H.%M.%S')).dmg"
    mv "$OUT" "$OLD" || fail "Could not move the old $NAME to the Trash. Please drag it to the Trash yourself and run this again."
    say "   The old $NAME was moved to the Trash."
fi
if ! hdiutil create -volname "SafeSweep $VERSION" -srcfolder "$STAGE" -fs HFS+ -format UDZO \
    -imagekey zlib-level=9 "$OUT" > "$WORK/hdiutil.log" 2>&1; then
    cat "$WORK/hdiutil.log"
    fail "hdiutil could not make the .dmg."
fi
if ! hdiutil verify "$OUT" > "$WORK/verify.log" 2>&1; then
    cat "$WORK/verify.log"
    fail "The .dmg was made but failed hdiutil's check. Please don't share it. Run this again."
fi
say "3. Made dist/$NAME ($(du -h "$OUT" | cut -f1 | tr -d ' '))"

say ""
say "Done. Before you upload it, try it like a buyer would:"
say "  1. Double-click dist/$NAME."
say "  2. Drag SafeSweep onto the Applications shortcut (choose Replace if asked)."
say "  3. Open SafeSweep from Applications. The yellow \"Preview mode\" button"
say "     at the top right should be on."
say "Buyers will also see Apple's \"could not verify\" warning the first time."
say "Read Me First.txt tells them how to open it (README.md explains why)."
