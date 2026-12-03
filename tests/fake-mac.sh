#!/bin/bash
# =============================================================================
#  SafeSweep test kit: builds a FAKE Mac (home folder, system folders and
#  stand-ins for Mac-only programs) inside the sandbox folder $ROOT.
#  Used by tests/run-tests.sh and tests/ui-dev-server.py. Never run it on its
#  own: it needs ROOT to be a fresh "safesweep-sandbox.*" folder.
# =============================================================================
case "${ROOT:-}" in */safesweep-sandbox.*) ;; *) echo "fake-mac.sh: ROOT must be a safesweep-sandbox folder" >&2; exit 1 ;; esac
H="$ROOT/home"; S="$ROOT/sys"

mk() { mkdir -p "$(dirname "$1")"; printf '%s' "${2:-some cached data 0123456789}" > "$1"; }
mkbig() { mkdir -p "$(dirname "$1")"; head -c "${2:-20000}" /dev/zero > "$1"; }
old() { touch -t 202001010101 "$1"; }   # make a file look old (Jan 2020)
oldtree() { find "$1" -exec touch -t 202001010101 {} \; ; }
plist() {   # file bundle-id [program]
    mkdir -p "$(dirname "$1")"
    {
        echo '<?xml version="1.0" encoding="UTF-8"?>'
        echo '<plist version="1.0"><dict>'
        echo "  <key>CFBundleIdentifier</key>"
        echo "  <string>$2</string>"
        echo "  <key>Label</key>"
        echo "  <string>$2</string>"
        if [ -n "${3:-}" ]; then echo "  <key>Program</key>"; echo "  <string>$3</string>"; fi
        echo '</dict></plist>'
    } > "$1"
}
mkapp() {   # name bundle-id [dir]
    local d="${3:-$S/Applications}/$1.app"
    plist "$d/Contents/Info.plist" "$2"
    mkbig "$d/Contents/MacOS/$1" 30000
}

# ---- stubs for Mac-only programs ---------------------------------------------
STUB="$ROOT/stubs"; mkdir -p "$STUB"
cat > "$STUB/PlistBuddy" << 'EOF'
#!/bin/bash
# Test stand-in for /usr/libexec/PlistBuddy: understands  -c "Print :Key[:0]" file
cmd="$2"; f="$3"
key="${cmd#Print :}"; key="${key%%:*}"
[ -f "$f" ] || exit 1
awk -v k="$key" '
    found && /<string>/ { sub(/.*<string>/, ""); sub(/<\/string>.*/, ""); print; done = 1; exit }
    index($0, "<key>" k "</key>") { found = 1 }
    END { exit !done }' "$f"
EOF
cat > "$STUB/osascript" << 'EOF'
#!/bin/bash
# Test stand-in: no dialogs in tests. Records that it was called.
echo "osascript $*" >> "$SAFESWEEP_TEST_ROOT/osascript.log"
cat > /dev/null
exit 1
EOF
cat > "$STUB/ps" << 'EOF'
#!/bin/bash
# Test stand-in: pretend these apps are running.
cat "$SAFESWEEP_TEST_ROOT/ps.txt" 2> /dev/null
EOF
cat > "$STUB/sw_vers" << 'EOF'
#!/bin/bash
echo "14.5"
EOF
for t in defaults qlmanage mdutil hdiutil diskutil route dscacheutil killall periodic sqlite3 plutil xcode-select \
    pmset ioreg vm_stat sysctl top codesign ditto lipo spctl tmutil launchctl xcrun brew mdfind; do
    printf '#!/bin/bash\necho "%s $*" >> "$SAFESWEEP_TEST_ROOT/tools.log"\nexit 1\n' "$t" > "$STUB/$t"
done
rm -f "$STUB/mdfind"       # no Spotlight in tests (SafeSweep then relies on its own app list)
chmod +x "$STUB"/*

export HOME="$H" SAFESWEEP_TEST=1 SAFESWEEP_TEST_ROOT="$ROOT" TMPDIR="$ROOT/tmp" PATH="$STUB:$PATH"
mkdir -p "$TMPDIR" "$H/.Trash"

# ---- the fake Mac --------------------------------------------------------------
L="$H/Library"
mkapp "Safari" "com.apple.Safari" "$S/Applications"
mkapp "Google Chrome" "com.google.Chrome"
mkapp "Slack" "com.tinyspeck.slackmacgap"
mkapp "Old Editor" "com.example.oldeditor"
mkapp "Premiere Pro 2026" "com.adobe.PremierePro.26" "$S/Applications/Adobe Premiere Pro 2026"
# Chrome is "running", nothing else is.
printf '%s\n' "$S/Applications/Google Chrome.app/Contents/MacOS/Google Chrome --type=browser" "/usr/bin/bash" > "$ROOT/ps.txt"

# Caches that can go
mkbig "$L/Caches/com.example.someapp/Cache.db" 40000
mkbig "$L/Caches/pip/http/abc" 30000
mkbig "$L/Caches/com.tinyspeck.slackmacgap/data" 25000
mkbig "$L/Application Support/Slack/Cache/Cache_Data/f1" 25000
mkbig "$L/Application Support/Slack/Code Cache/js/x" 12000
mkbig "$L/Logs/SomeApp/app.log" 15000
mkbig "$L/Logs/DiagnosticReports/Thing_2025.ips" 8000
mkbig "$L/Caches/com.adobe.PremierePro.26/peak" 20000
mkbig "$L/Application Support/Adobe/Common/Media Cache Files/clip.cfa" 50000
mkbig "$H/Movies/CacheClip/x.dvcc" 30000
mkbig "$H/.npm/_cacache/content/a" 22000
mkbig "$H/Downloads/movie.mp4.crdownload" 10000; old "$H/Downloads/movie.mp4.crdownload"
mkbig "$H/Downloads/new.part" 10000                          # downloading right now: must stay
mkbig "$L/Application Support/WeirdElectron/GPUCache/data_0" 9000
mkbig "$L/Application Support/WeirdElectron/Cache/Cache_Data/x" 9000
mkbig "$L/Application Support/WeirdElectron/Local Storage/leveldb/keep" 9000   # real data: must stay
# Caches of a running app (Chrome): must stay
mkbig "$L/Caches/Google/Chrome/Default/Cache/f" 30000
mkbig "$L/Application Support/Google/Chrome/Default/Code Cache/js/f" 30000
mkbig "$L/Caches/com.google.Chrome/x" 30000
# Never touched
mkbig "$L/Caches/com.apple.Safari/WebKitCache" 30000        # Apple: only its own row (Safari not running -> may go)
mkbig "$L/Caches/com.agilebits.onepassword7/x" 10000        # password manager: never
mkbig "$L/Keychains/login.keychain-db" 5000
mkbig "$L/Mail/V10/x.emlx" 5000
mkbig "$H/Documents/Project.prproj" 5000
mkbig "$H/Documents/Important.psd" 5000
# Leftovers of a deleted app (old, nothing installed has this ID)
mkbig "$L/Caches/net.goneapp.helper/x" 9000; oldtree "$L/Caches/net.goneapp.helper"
mkbig "$L/Saved Application State/com.goneapp.main.savedState/data.data" 9000; oldtree "$L/Saved Application State/com.goneapp.main.savedState"
# A system log and a dead background service (need the password)
mkbig "$S/Library/Logs/DiagnosticReports/kernel_2019.panic" 9000; old "$S/Library/Logs/DiagnosticReports/kernel_2019.panic"
plist "$S/Library/LaunchDaemons/com.goneapp.daemon.plist" "com.goneapp.daemon" "/Library/PrivilegedHelperTools/com.goneapp.daemon"
# A protected item (from the user's protected list)
mkbig "$L/Caches/com.example.keepme/x" 9000
mkdir -p "$L/Application Support/SafeSweep"
printf '%s\n' "# my protected list" "~/Library/Caches/com.example.keepme" > "$L/Application Support/SafeSweep/protected.txt"
# Installer files
mkbig "$H/Downloads/Setup-Tool.dmg" 40000; old "$H/Downloads/Setup-Tool.dmg"
mkbig "$H/Downloads/fresh.pkg" 40000
mkbig "$H/Documents/Archive/old-project.dmg" 40000; old "$H/Documents/Archive/old-project.dmg"
# A coding project with a real and a fake build folder
mkbig "$H/Projects/web/node_modules/lib/index.js" 30000
mk "$H/Projects/web/package.json" '{}'; mk "$H/Projects/web/package-lock.json" '{}'
oldtree "$H/Projects/web/node_modules"
mkbig "$H/Projects/notes/build/summary.txt" 9000             # no project file: must stay
