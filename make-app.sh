#!/bin/bash
# =============================================================================
#  Build SweeperA.app: the Mac app with the SweeperA window.
#  Run it ON YOUR MAC, from this folder, in Terminal:   bash make-app.sh
#
#  What it does (and nothing else):
#   1. Turns app/main.swift (the small window program) into a Mac program
#      for Apple Silicon and Intel Macs.
#   2. Puts it in SweeperA.app with the "sweepera" engine and the window's
#      page (ui/app.html), plus your icon if you have one.
#   3. Signs it for use on Macs (a free "ad-hoc" signature, needed on Apple Silicon).
#  The app goes in the "build" folder here. It installs nothing, needs no
#  password and deletes none of your files. An older build/SweeperA.app goes
#  to the Trash.
#
#  It needs Apple's free Command Line Tools. If they are missing, this script
#  tells you the one command that installs them.
#
#  Your own app icon (optional): save a square 1024 x 1024 PNG as  icon.png
#  in this folder (or a ready-made icon.icns).
#
#  make-dmg.sh and install.sh use:   bash make-app.sh --out <folder> --quiet
# =============================================================================
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
SRC="$HERE/sweepera"
SWIFT="$HERE/app/main.swift"
PAGE="$HERE/ui/app.html"

OUTDIR=""
QUIET=0
say() { [ "$QUIET" = "1" ] || printf '%s\n' "$*"; }
fail() { printf '%s\n' "$*"; exit 1; }

while [ $# -gt 0 ]; do
    case "$1" in
        --out)
            [ $# -ge 2 ] || fail "--out needs a folder. Nothing was made."
            OUTDIR="$2"
            shift 2 ;;
        --quiet) QUIET=1; shift ;;
        *) fail "Unknown option: $1   (use:  bash make-app.sh)" ;;
    esac
done

[ "$(uname -s)" = "Darwin" ] || fail "This must run on a Mac (it uses Mac-only tools). Nothing was made."
[ "$(id -u)" != "0" ] || fail "Please run this as yourself (without sudo):  bash make-app.sh"
[ -f "$SRC" ] || fail "Can't find the 'sweepera' file next to make-app.sh. Please run this from the SweeperA folder."
[ -f "$SWIFT" ] || fail "Can't find app/main.swift. Please run this from the SweeperA folder. Nothing was made."
[ -f "$PAGE" ] || fail "Can't find ui/app.html. Please run this from the SweeperA folder. Nothing was made."
/bin/bash -n "$SRC" || fail "The 'sweepera' file has a mistake in it (syntax check failed). Nothing was made."
for t in lipo codesign plutil xattr; do
    command -v "$t" > /dev/null 2>&1 || fail "The Mac tool '$t' is missing. Nothing was made."
done
# "xcode-select -p" only checks; it never opens Apple's installer by itself.
if ! xcode-select -p > /dev/null 2>&1 || ! xcrun --find swiftc > /dev/null 2>&1; then
    printf '%s\n' \
        "To build the app, your Mac needs Apple's free Command Line Tools" \
        "(they include the Swift compiler; about 1 GB, no Apple account needed)." \
        "" \
        "1. Run this in Terminal:      xcode-select --install" \
        "2. Click Install in the window that opens, and wait until it says done." \
        "3. Then run this again:       bash make-app.sh" \
        "" \
        "Nothing was made."
    exit 2
fi
VERSION=$(sed -n 's/^SS_VERSION="\(.*\)"/\1/p' "$SRC" | head -n 1)
[ -n "$VERSION" ] || fail "Can't read the version number from the 'sweepera' file. Nothing was made."

if [ -n "$OUTDIR" ]; then
    [ -d "$OUTDIR" ] || fail "The folder $OUTDIR does not exist. Nothing was made."
    OUTDIR=$(cd "$OUTDIR" && pwd)
    [ ! -e "$OUTDIR/SweeperA.app" ] || fail "$OUTDIR already has a SweeperA.app in it. Nothing was made."
    FINAL="$OUTDIR/SweeperA.app"
else
    FINAL="$HERE/build/SweeperA.app"
fi

# A private work folder. Only this folder is cleared at the end.
WORK=$(mktemp -d "${TMPDIR:-/tmp}/sweepera-build.XXXXXX") || fail "Could not make a work folder. Nothing was made."
cleanup() { case "$WORK" in */sweepera-build.*) rm -rf "$WORK" ;; esac; }
trap cleanup EXIT
APP="$WORK/SweeperA.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/ui" || fail "Could not make a work folder. Nothing was made."

say ""
say "Building SweeperA.app $VERSION"
say "------------------------------"

# 1. The window program, for both kinds of Mac
SDK=$(xcrun --sdk macosx --show-sdk-path 2> /dev/null)
build_arch() {   # arm64 | x86_64  ->  $WORK/SweeperA-<arch>
    if [ -n "$SDK" ]; then
        xcrun swiftc -sdk "$SDK" -O -swift-version 5 -module-name SweeperA -target "$1-apple-macos11.0" \
            -o "$WORK/SweeperA-$1" "$SWIFT" > "$WORK/swiftc-$1.log" 2>&1
    else
        xcrun swiftc -O -swift-version 5 -module-name SweeperA -target "$1-apple-macos11.0" \
            -o "$WORK/SweeperA-$1" "$SWIFT" > "$WORK/swiftc-$1.log" 2>&1
    fi
}
HOST=$(uname -m)
case "$HOST" in arm64 | x86_64) ;; *) HOST=arm64 ;; esac
OTHER=x86_64
[ "$HOST" = "x86_64" ] && OTHER=arm64
say "1. Building the window program (this can take a minute)..."
if ! build_arch "$HOST"; then
    cat "$WORK/swiftc-$HOST.log"
    fail "The Swift compiler could not build app/main.swift (the message above says why). Nothing was made."
fi
BIN="$APP/Contents/MacOS/SweeperA"
if build_arch "$OTHER" && lipo -create -output "$BIN" "$WORK/SweeperA-$HOST" "$WORK/SweeperA-$OTHER" 2> /dev/null; then
    FOR="Apple Silicon and Intel Macs"
else
    cp "$WORK/SweeperA-$HOST" "$BIN" || fail "Could not copy the window program into the app. Nothing was made."
    FOR="$HOST Macs only: the $OTHER part could not be built"
fi
chmod 755 "$BIN"

# 2. The engine, the window's page, the settings file and the icon
cp "$SRC" "$APP/Contents/Resources/sweepera" && chmod 755 "$APP/Contents/Resources/sweepera" &&
    cp "$PAGE" "$APP/Contents/Resources/ui/app.html" ||
    fail "Could not copy SweeperA's files into the app. Nothing was made."

ICON="" ICON_FROM=""
if [ -f "$HERE/icon.icns" ]; then
    ICON="$HERE/icon.icns" ICON_FROM="icon.icns"
elif [ -f "$HERE/icon.png" ]; then
    SET="$WORK/AppIcon.iconset"
    mkdir -p "$SET" || fail "Could not make a work folder for the icon. Nothing was made."
    for s in 16 32 128 256 512; do
        sips -s format png -z "$s" "$s" "$HERE/icon.png" --out "$SET/icon_${s}x${s}.png" > /dev/null 2>&1 &&
            sips -s format png -z $((s * 2)) $((s * 2)) "$HERE/icon.png" --out "$SET/icon_${s}x${s}@2x.png" > /dev/null 2>&1 ||
            fail "Could not resize icon.png (is it a real PNG file?). Nothing was made."
    done
    iconutil -c icns "$SET" -o "$WORK/AppIcon.icns" > /dev/null 2>&1 || fail "Could not turn icon.png into a Mac icon. Nothing was made."
    ICON="$WORK/AppIcon.icns" ICON_FROM="icon.png"
fi
ICON_LINES=""
if [ -n "$ICON" ]; then
    cp "$ICON" "$APP/Contents/Resources/AppIcon.icns" || fail "Could not copy the icon into the app. Nothing was made."
    ICON_LINES="	<key>CFBundleIconFile</key>
	<string>AppIcon</string>"
fi

# CFBundleDocumentTypes: you can drop an app on SweeperA's Dock icon (or use Open With).
# "Alternate" means SweeperA is never the normal way to open an app: double-clicking still starts it.
cat > "$APP/Contents/Info.plist" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleDevelopmentRegion</key>
	<string>en</string>
	<key>CFBundleExecutable</key>
	<string>SweeperA</string>
	<key>CFBundleIdentifier</key>
	<string>com.sweepera.app</string>
	<key>CFBundleInfoDictionaryVersion</key>
	<string>6.0</string>
	<key>CFBundleName</key>
	<string>SweeperA</string>
	<key>CFBundleDisplayName</key>
	<string>SweeperA</string>
	<key>CFBundlePackageType</key>
	<string>APPL</string>
	<key>CFBundleShortVersionString</key>
	<string>$VERSION</string>
	<key>CFBundleVersion</key>
	<string>$VERSION</string>
$ICON_LINES
	<key>LSMinimumSystemVersion</key>
	<string>11.0</string>
	<key>LSApplicationCategoryType</key>
	<string>public.app-category.utilities</string>
	<key>NSHighResolutionCapable</key>
	<true/>
	<key>NSHumanReadableCopyright</key>
	<string>Designed by Adithya.G</string>
	<key>NSPrincipalClass</key>
	<string>NSApplication</string>
	<key>NSAppleEventsUsageDescription</key>
	<string>SweeperA uses Finder to move items to the Trash and to show them to you.</string>
	<key>CFBundleDocumentTypes</key>
	<array>
		<dict>
			<key>CFBundleTypeName</key>
			<string>App to remove</string>
			<key>CFBundleTypeRole</key>
			<string>Viewer</string>
			<key>LSHandlerRank</key>
			<string>Alternate</string>
			<key>LSItemContentTypes</key>
			<array>
				<string>com.apple.application-bundle</string>
			</array>
		</dict>
	</array>
</dict>
</plist>
EOF
plutil -lint "$APP/Contents/Info.plist" > /dev/null 2>&1 || fail "The app's settings file (Info.plist) came out wrong. Nothing was made."
if [ -n "$ICON" ]; then
    say "2. Added the engine, the window page and your $ICON_FROM"
else
    say "2. Added the engine and the window page (standard icon: put icon.png or icon.icns in this folder to use your own)"
fi

# 3. Signature (free, "ad-hoc": Apple Silicon Macs need one to open the app)
xattr -cr "$APP" 2> /dev/null   # signing fails if files carry Finder info or download marks
if ! codesign --force --sign - "$APP" > "$WORK/codesign.log" 2>&1 || ! codesign --verify "$APP" > /dev/null 2>&1; then
    cat "$WORK/codesign.log"
    fail "Could not sign the app. Nothing was made."
fi
say "3. Signed the app"

# Put it in place
if [ -z "$OUTDIR" ]; then
    mkdir -p "$HERE/build" || fail "Could not make the 'build' folder. Nothing was made."
    if [ -e "$FINAL" ]; then
        OLD="$HOME/.Trash/SweeperA (old build $(date '+%Y-%m-%d %H.%M.%S')).app"
        mv "$FINAL" "$OLD" || fail "Could not move the old build/SweeperA.app to the Trash. Please drag it to the Trash yourself and run this again."
        say "   The old build/SweeperA.app was moved to the Trash."
    fi
fi
mv "$APP" "$FINAL" || fail "Could not move the finished app to $FINAL."

if [ "$QUIET" = "1" ]; then
    printf 'Built SweeperA.app (for %s%s)\n' "$FOR" "${ICON_FROM:+, with your $ICON_FROM}"
else
    say ""
    say "Done: build/SweeperA.app (for $FOR)"
    say ""
    say "Try it: open the build folder in Finder and double-click SweeperA."
    say "It starts in Preview mode (the switch at the bottom of the sidebar): it only"
    say "shows what it would do and moves nothing."
    say "To make the file for Gumroad, run:   bash make-dmg.sh"
fi
