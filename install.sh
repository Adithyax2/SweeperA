#!/bin/bash
# =============================================================================
#  SafeSweep installer.   Run it from this folder in Terminal:   bash install.sh
#
#  What it does (and nothing else):
#   1. Copies the "safesweep" program to ~/.local/bin (your own user folder,
#      no password needed).
#   2. Asks before adding ~/.local/bin to your PATH in ~/.zshrc (so you can
#      type "safesweep" in Terminal). A backup of ~/.zshrc is kept.
#   3. Asks before making the SafeSweep app (double-click to use it) in
#      /Applications, or ~/Applications. With Apple's free Command Line Tools
#      it builds the full SafeSweep window (make-app.sh); without them it makes
#      a simpler app that asks in small dialog windows.
#  It never deletes anything. Running it again updates SafeSweep.
# =============================================================================
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
SRC="$HERE/safesweep"
BIN="$HOME/.local/bin"
RC="$HOME/.zshrc"
case "${SHELL:-}" in */bash) RC="$HOME/.bash_profile" ;; esac
BEGIN_MARK="# >>> SafeSweep >>>"
END_MARK="# <<< SafeSweep <<<"

say() { printf '%s\n' "$*"; }
ask() {   # question -> 0 for yes
    local a
    printf '%s [yes/no]: ' "$1"
    read -r a || a=""
    case "$a" in y | Y | yes | YES | Yes) return 0 ;; esac
    return 1
}

if [ "$(uname -s)" != "Darwin" ]; then
    say "SafeSweep is made for macOS. This computer is not a Mac, so nothing was installed."
    exit 1
fi
if [ "$(id -u)" = "0" ]; then
    say "Please run this as yourself (without sudo):  bash install.sh"
    exit 1
fi
if [ ! -f "$SRC" ]; then
    say "Can't find the 'safesweep' file next to install.sh. Please run this from the SafeSweep folder."
    exit 1
fi
if ! /bin/bash -n "$SRC"; then
    say "The 'safesweep' file looks damaged (syntax check failed). Please download SafeSweep again."
    exit 1
fi
VERSION=$(sed -n 's/^SS_VERSION="\(.*\)"/\1/p' "$SRC" | head -n 1)

say ""
say "Installing SafeSweep $VERSION"
say "----------------------------"

# 1. The command-line program
mkdir -p "$BIN"
cp "$SRC" "$BIN/safesweep.new" && chmod 755 "$BIN/safesweep.new" && mv -f "$BIN/safesweep.new" "$BIN/safesweep" || {
    say "Could not copy SafeSweep to $BIN. Nothing else was changed."
    exit 1
}
xattr -d com.apple.quarantine "$BIN/safesweep" 2> /dev/null
say "1. Copied the program to ~/.local/bin/safesweep"

# 2. PATH, so "safesweep" works in Terminal
case ":$PATH:" in
    *":$BIN:"*) say "2. ~/.local/bin is already in your PATH" ;;
    *)
        if grep -F -q "$BEGIN_MARK" "$RC" 2> /dev/null; then
            say "2. Your $(basename "$RC") already has SafeSweep's PATH line (open a new Terminal window to use it)"
        elif ask "2. Add ~/.local/bin to your PATH in ~/$(basename "$RC"), so you can type 'safesweep' in Terminal?"; then
            [ -f "$RC" ] && cp -p "$RC" "$RC.safesweep-backup-$(date +%Y%m%d-%H%M%S)"
            printf '\n%s\nexport PATH="$HOME/.local/bin:$PATH"\n%s\n' "$BEGIN_MARK" "$END_MARK" >> "$RC"
            say "   Done (a backup of the old file was kept). Open a NEW Terminal window to use it."
        else
            say "   Skipped. You can always run it as:  ~/.local/bin/safesweep"
        fi ;;
esac

# 3. The app (windows and buttons)
APP_MADE=0
APPDIR="/Applications"
[ -w "$APPDIR" ] || APPDIR="$HOME/Applications"
if ask "3. Make the SafeSweep app (double-click it, no Terminal needed) in $APPDIR?"; then
    mkdir -p "$APPDIR"
    WORK=$(mktemp -d "${TMPDIR:-/tmp}/safesweep-app.XXXXXX") || exit 1
    APP="$WORK/SafeSweep.app"
    BUILT=0
    # The full SafeSweep window needs Apple's free Command Line Tools.
    # ("xcode-select -p" only checks; it never starts Apple's installer.)
    if [ -f "$HERE/make-app.sh" ] && xcode-select -p > /dev/null 2>&1 && xcrun --find swiftc > /dev/null 2>&1; then
        if LINE=$(/bin/bash "$HERE/make-app.sh" --out "$WORK" --quiet) && [ -d "$APP" ]; then
            BUILT=1
            say "   $LINE"
        else
            printf '%s\n' "$LINE"
            say "   Could not build the SafeSweep window, so this makes the simpler app instead."
        fi
    else
        say "   Apple's Command Line Tools are not on this Mac, so this makes the simpler"
        say "   app (it asks in small dialog windows). For the full SafeSweep window, run"
        say "   xcode-select --install  and then run install.sh again."
    fi
    if [ "$BUILT" = "0" ]; then
        # The simpler app: a tiny AppleScript app that starts SafeSweep in its "dialogs" mode.
        if ! /usr/bin/osacompile -o "$APP" \
            -e 'on run' \
            -e '    set ss to POSIX path of (path to me) & "Contents/Resources/safesweep"' \
            -e '    try' \
            -e '        do shell script "/bin/bash " & quoted form of ss & " --gui > /dev/null 2>&1"' \
            -e '    end try' \
            -e 'end run' 2> "$WORK/osacompile.log"; then
            say "   Could not build the app (osacompile failed). You can still use SafeSweep in Terminal."
            cat "$WORK/osacompile.log"
        else
            cp "$SRC" "$APP/Contents/Resources/safesweep" && chmod 755 "$APP/Contents/Resources/safesweep"
            PL="$APP/Contents/Info.plist"
            /usr/bin/plutil -replace CFBundleIdentifier -string "com.safesweep.app" "$PL"
            /usr/bin/plutil -replace CFBundleName -string "SafeSweep" "$PL"
            /usr/bin/plutil -replace CFBundleShortVersionString -string "$VERSION" "$PL"
            /usr/bin/plutil -replace NSAppleEventsUsageDescription -string \
                "SafeSweep uses Finder to move items to the Trash, and shows its questions in small windows." "$PL"
            /usr/bin/codesign --force --deep --sign - "$APP" > /dev/null 2>&1   # local signature, needed on Apple Silicon
            BUILT=1
        fi
        rm -f "$WORK/osacompile.log"
    fi
    if [ "$BUILT" = "1" ]; then
        if [ -e "$APPDIR/SafeSweep.app" ]; then
            # Keep the old app in the Trash instead of deleting it.
            OLD="$HOME/.Trash/SafeSweep (old $(date '+%Y-%m-%d %H.%M.%S')).app"
            mv "$APPDIR/SafeSweep.app" "$OLD" 2> /dev/null || {
                say "   Could not move the old SafeSweep app out of the way. Please drag it to the Trash and run install.sh again."
                exit 1
            }
        fi
        mv "$APP" "$APPDIR/SafeSweep.app" && APP_MADE=1 && say "   Made $APPDIR/SafeSweep.app"
    fi
    rmdir "$WORK" 2> /dev/null
else
    say "   Skipped. Run install.sh again any time to make the app."
fi

say ""
say "All set. SafeSweep starts in PREVIEW mode: it only shows what it would do."
say ""
say "Try it first (changes nothing):"
say "   ~/.local/bin/safesweep clean --dry-run"
if [ "$APP_MADE" = "1" ]; then
    say "Or open the SafeSweep app in $APPDIR (the first time, macOS may ask"
    say "you to allow it: see README.md, \"The first time you open the app\")."
fi
say "README.md explains every button and command."
