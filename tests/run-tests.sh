#!/bin/bash
# =============================================================================
#  SweeperA test kit.
#
#  Builds a FAKE home folder and FAKE system folders inside a new sandbox
#  folder, then runs SweeperA against them. Your real files are never used:
#  SweeperA's test mode refuses any path outside the sandbox.
#
#  Run:   bash tests/run-tests.sh            (on a Mac or any computer with bash)
#  Keep the sandbox for a look afterwards:   KEEP=1 bash tests/run-tests.sh
# =============================================================================
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
APP="$HERE/../sweepera"
BASE="${SWEEPERA_TEST_BASE:-${TMPDIR:-/tmp}}"
# On Windows (Git Bash) turn C:/x into /c/x, so paths look like Mac paths.
command -v cygpath > /dev/null 2>&1 && BASE=$(cygpath -u "$BASE")
# On a Mac, TMPDIR ends with "/". Drop it, so sandbox paths have no "//" in them.
BASE="${BASE%/}"
ROOT=$(mktemp -d "$BASE/sweepera-sandbox.XXXXXX") || exit 1
case "$ROOT" in */sweepera-sandbox.*) ;; *) echo "odd sandbox path, stopping"; exit 1 ;; esac
H="$ROOT/home"; S="$ROOT/sys"
# The Mac app runs SweeperA with the Mac's own /bin/bash (version 3.2), so the tests do too.
if [ -n "${SWEEPERA_BASH:-}" ]; then SS_BASH="$SWEEPERA_BASH"
elif [ "$(uname -s)" = "Darwin" ]; then SS_BASH=/bin/bash
else SS_BASH=bash; fi
PASS=0; FAIL=0; FAILED=""

cleanup() {
    if [ "${KEEP:-0}" = "1" ]; then echo "Sandbox kept at: $ROOT"; return; fi
    case "$ROOT" in */sweepera-sandbox.*) rm -rf "$ROOT" ;; esac
}
trap cleanup EXIT

ok() { PASS=$((PASS + 1)); printf '  ok    %s\n' "$1"; }
bad() { FAIL=$((FAIL + 1)); FAILED="$FAILED
  - $1"; printf '  FAIL  %s\n' "$1"; show_why; }
# After a failed check, show what SweeperA printed (once per command, first 15 failures only).
RUNS=0; SHOWN=-1; LAST_KIND=""
show_why() {
    [ "$FAIL" -le 15 ] && [ "$SHOWN" != "$RUNS" ] || return 0
    SHOWN=$RUNS
    case "$LAST_KIND" in
        run) echo "        SweeperA printed (last lines):"; tail -n 15 "$ROOT/last-output.txt" | sed 's/^/        | /' ;;
        api) echo "        SweeperA answered:"; cut -c1-600 "$ROOT/api.json" | sed 's/^/        | /'
             if [ -s "$ROOT/api.err" ]; then echo "        and printed these errors:"; tail -n 10 "$ROOT/api.err" | sed 's/^/        | /'; fi ;;
    esac
}
check() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }   # name, test
exists() { [ -e "$1" ] || [ -L "$1" ]; }
gone() { ! exists "$1"; }
in_trash() {   # original path under home -> 0 if it is inside a SweeperA Trash folder
    local rel="${1#"$H"/}" d
    for d in "$H/.Trash/SweeperA "*; do [ -e "$d/Home/$rel" ] && return 0; done
    return 1
}
. "$HERE/fake-mac.sh"   # helpers (mk, mkbig, mkapp...), stand-in programs and the fake Mac

run() {   # answers command...  (answers are typed in, one per line)
    local answers="$1"; shift
    RUNS=$((RUNS + 1)); LAST_KIND=run
    printf '%b' "$answers" | "$SS_BASH" "$APP" "$@" > "$ROOT/last-output.txt" 2>&1
    echo $? > "$ROOT/last-rc.txt"
}
out_has() { grep -F -q -- "$1" "$ROOT/last-output.txt"; }


# Every file and folder, except SweeperA's own log and settings folders.
snapshot() {
    (cd "$ROOT" && find home sys -print | grep -v -e 'Library/Logs/SweeperA' -e 'Library/Application Support/SweeperA' | LC_ALL=C sort) > "$1"
}

echo
echo "SweeperA tests (sandbox: $ROOT)"
echo "Running SweeperA with: $SS_BASH (version $("$SS_BASH" -c 'echo $BASH_VERSION'))"
echo
echo "1. Basic commands"
run "" --version;        check "version prints" 'out_has "SweeperA version"'
run "" --help;           check "help lists the commands" 'out_has "uninstall" && out_has "empty-trash"'
run "" clean --help;     check "clean help" 'out_has "--external"'
run "" nonsense;         check "unknown command is refused" '[ "$(cat "$ROOT/last-rc.txt")" = "2" ]'
# Every part of SweeperA must load in the bash that runs it. (Odd text can make the
# Mac's old bash 3.2 quietly skip whole parts of a script, with no error at all.)
grep -v -x 'ss_main "$@"' "$APP" > "$ROOT/parts.sh"
grep -E '^[a-z_]+\(\) *\{' "$APP" | sed 's/().*//' | LC_ALL=C sort -u > "$ROOT/parts-want.txt"
"$SS_BASH" -c '. "$1" > /dev/null 2>&1; declare -F' _ "$ROOT/parts.sh" < /dev/null | awk '{ print $3 }' | LC_ALL=C sort -u > "$ROOT/parts-have.txt"
LC_ALL=C comm -23 "$ROOT/parts-want.txt" "$ROOT/parts-have.txt" > "$ROOT/parts-missing.txt"
LAST_KIND=""
check "every part of SweeperA loads in this bash" '[ -s "$ROOT/parts-want.txt" ] && [ ! -s "$ROOT/parts-missing.txt" ]'
if [ -s "$ROOT/parts-missing.txt" ]; then echo "        not loaded: $(tr '\n' ' ' < "$ROOT/parts-missing.txt")"; fi
check "JSON lists are built in their own step (bash 3.2 rule)" '! grep -n -E "\"[^\"]*\\\$\(jawk" "$APP"'

echo
echo "2. Clean, preview only (--dry-run): nothing may change"
snapshot "$ROOT/before.txt"
run "\n" clean --dry-run
snapshot "$ROOT/after.txt"
check "dry run changed no file" 'cmp -s "$ROOT/before.txt" "$ROOT/after.txt"'
check "dry run says PREVIEW ONLY" 'out_has "PREVIEW ONLY"'
check "preview list file was written" '[ -s "$L/Logs/SweeperA/last-preview.txt" ]'
P="$L/Logs/SweeperA/last-preview.txt"
check "preview lists a normal cache" 'grep -F -q "com.example.someapp" "$P"'
check "preview lists Adobe Media Cache" 'grep -F -q "Media Cache Files/clip.cfa" "$P"'
check "preview lists DaVinci CacheClip" 'grep -F -q "CacheClip/x.dvcc" "$P"'
check "preview lists web caches of an unknown Electron app" 'grep -F -q "WeirdElectron/GPUCache/data_0" "$P"'
check "preview does NOT list Electron app real data" '! grep -F -q "Local Storage" "$P"'
check "Chrome is open, so its caches are skipped" '! grep -F -q "Google/Chrome" "$P" && ! grep -F -q "com.google.Chrome" "$P"'
check "the skipped app is named in the output" 'out_has "Google Chrome"'
check "password manager cache never listed" '! grep -F -q "onepassword" "$P"'
check "protected-list item never listed" '! grep -F -q "keepme" "$P"'
check "keychain / Mail / documents never listed" '! grep -F -q -e Keychains -e "/Mail/" -e Documents "$P"'
check "a download still in progress is not listed" '! grep -F -q "new.part" "$P"'
check "an old broken download is listed" 'grep -F -q "movie.mp4.crdownload" "$P"'

echo
echo "3. Clean for real, but answer 'no' at the last question"
snapshot "$ROOT/before.txt"
run "\n\n" clean
snapshot "$ROOT/after.txt"
check "saying no changed nothing" 'cmp -s "$ROOT/before.txt" "$ROOT/after.txt"'

echo
echo "4. Clean for real: accept the default ticks, type yes"
run "\nyes\n" clean
check "a normal cache went to the Trash" 'gone "$L/Caches/com.example.someapp" && in_trash "$L/Caches/com.example.someapp"'
check "pip cache went to the Trash" 'in_trash "$L/Caches/pip"'
check "Adobe Media Cache went to the Trash" 'in_trash "$L/Application Support/Adobe/Common/Media Cache Files/clip.cfa"'
check "Electron app real data stayed" 'exists "$L/Application Support/WeirdElectron/Local Storage/leveldb/keep"'
check "Chrome caches stayed (Chrome is open)" 'exists "$L/Caches/Google/Chrome/Default/Cache/f" && exists "$L/Caches/com.google.Chrome/x"'
check "password manager cache stayed" 'exists "$L/Caches/com.agilebits.onepassword7/x"'
check "protected item stayed" 'exists "$L/Caches/com.example.keepme/x"'
check "keychain, Mail, documents stayed" 'exists "$L/Keychains/login.keychain-db" && exists "$L/Mail/V10/x.emlx" && exists "$H/Documents/Project.prproj"'
check "unticked items (password items, dead services) stayed" 'exists "$S/Library/Logs/DiagnosticReports/kernel_2019.panic" && exists "$S/Library/LaunchDaemons/com.goneapp.daemon.plist"'
check "a download in progress stayed" 'exists "$H/Downloads/new.part"'
check "a run record (for Undo) was written" '[ -n "$(ls "$L/Application Support/SweeperA/runs/" 2>/dev/null)" ]'
check "history log was written" 'grep -q "clean" "$L/Logs/SweeperA/history.log"'
check "summary says where things went" 'out_has "in your Trash"'

echo
echo "5. Undo the last clean"
run "yes\n" undo --last
check "the normal cache is back" 'exists "$L/Caches/com.example.someapp/Cache.db"'
check "Adobe Media Cache is back" 'exists "$L/Application Support/Adobe/Common/Media Cache Files/clip.cfa"'
check "nothing of it is left in the Trash" '! in_trash "$L/Caches/com.example.someapp"'
check "run record marked as restored" '[ -n "$(ls "$L/Application Support/SweeperA/runs/" | grep restored)" ]'

echo
echo "6. Clean with everything ticked (a = all), including password items"
run "a\n\nyes\n" clean
check "leftover of a deleted app went to the Trash" 'in_trash "$L/Saved Application State/com.goneapp.main.savedState"'
check "dead system service went to the Trash (admin step)" 'gone "$S/Library/LaunchDaemons/com.goneapp.daemon.plist" && ls "$H/.Trash/"SweeperA*/Computer/Library/LaunchDaemons/com.goneapp.daemon.plist > /dev/null 2>&1'
check "Chrome caches still stayed" 'exists "$L/Caches/Google/Chrome/Default/Cache/f"'
check "password manager cache still stayed" 'exists "$L/Caches/com.agilebits.onepassword7/x"'

echo
echo "7. Installer files"
run "\nyes\n" installer
check "old .dmg went to the Trash" 'in_trash "$H/Downloads/Setup-Tool.dmg"'
check "today's .pkg stayed (unticked)" 'exists "$H/Downloads/fresh.pkg"'
check "an old .dmg in Documents stayed (unticked)" 'exists "$H/Documents/Archive/old-project.dmg"'

echo
echo "8. Purge build folders"
run "\nyes\n" purge
check "real node_modules went to the Trash" 'in_trash "$H/Projects/web/node_modules"'
check "a build folder without a project file stayed" 'exists "$H/Projects/notes/build/summary.txt"'

echo
echo "9. Uninstall an app"
mkbig "$L/Caches/com.example.oldeditor/c" 9000
plist "$L/Preferences/com.example.oldeditor.plist" "x"
mkbig "$L/Application Support/com.example.oldeditor/db" 9000
run "\nyes\n" uninstall "Old Editor"
check "the app went to the Trash" 'gone "$S/Applications/Old Editor.app" && ls -d "$H/.Trash/"SweeperA*/Computer/Applications/"Old Editor.app" > /dev/null 2>&1'
check "its cache and settings went too" 'in_trash "$L/Caches/com.example.oldeditor" && in_trash "$L/Preferences/com.example.oldeditor.plist"'
run "" uninstall Safari
check "Apple's Safari is never offered" 'exists "$S/Applications/Safari.app"'

echo
echo "10. Empty Trash: only SweeperA's own folders, after typing the exact words"
mkbig "$H/.Trash/my-own-thing.txt" 3000
run "yes\n" empty-trash --dry-run
check "preview shows the folders and the size, deletes nothing" 'out_has "PREVIEW ONLY" && out_has "SweeperA 20" && out_has "hold about" && [ -n "$(ls -d "$H/.Trash/"SweeperA* 2>/dev/null)" ]'
run "no\n" empty-trash
check "answering no deletes nothing" '[ -n "$(ls -d "$H/.Trash/"SweeperA* 2>/dev/null)" ]'
run "delete them for good\n" empty-trash
check "wrong words (not 'yes') delete nothing" '[ -n "$(ls -d "$H/.Trash/"SweeperA* 2>/dev/null)" ]'
check "there is no 'empty the whole Trash' choice" '! out_has "whole Trash"'
run "yes\n" empty-trash
check "SweeperA folders in the Trash are gone" '[ -z "$(ls -d "$H/.Trash/"SweeperA* 2>/dev/null)" ]'
check "your own item in the Trash stayed" 'exists "$H/.Trash/my-own-thing.txt"'

echo
echo "11. External drive (hidden Mac files)"
V="$S/Volumes/MyDrive"
mkbig "$V/.TemporaryItems/folders.501/x" 9000
mkbig "$V/Footage/._clip.mov" 4000
mkbig "$V/Footage/.DS_Store" 6000
mkbig "$V/Footage/clip.mov" 50000
run "\nyes\n" clean --external "$V"
check "default: only .TemporaryItems moved" 'gone "$V/.TemporaryItems" && exists "$V/Footage/._clip.mov"'
check "the real footage stayed" 'exists "$V/Footage/clip.mov"'
run "a\n\nyes\n" clean --external "$V"
check "with everything ticked: ._ and .DS_Store files moved" 'gone "$V/Footage/._clip.mov" && gone "$V/Footage/.DS_Store"'
check "the real footage still stayed" 'exists "$V/Footage/clip.mov"'

echo
echo "12. The menu starts in preview mode"
mkbig "$L/Caches/com.example.menutest/x" 9000
snapshot "$ROOT/before.txt"
run "1\n\n\n\n"
snapshot "$ROOT/after.txt"
check "menu -> Clean only previews at first" 'out_has "Preview mode is ON" && out_has "PREVIEW ONLY"'
check "menu preview changed no file" 'cmp -s "$ROOT/before.txt" "$ROOT/after.txt"'

echo
echo "13. Other commands run without errors"
run "\n" optimize --dry-run;  check "optimize preview" 'out_has "PREVIEW ONLY"'
run "" touchid status;        check "touchid status" '[ "$(cat "$ROOT/last-rc.txt")" = "0" ]'
run "" history;               check "history lists runs" 'out_has "clean"'
run "q\n" analyze;            check "analyze opens and quits" '[ "$(cat "$ROOT/last-rc.txt")" = "0" ]'
run "" status --once;         check "status --once prints a snapshot" '[ "$(cat "$ROOT/last-rc.txt")" = "0" ]'
run "" uninstall --list;      check "uninstall --list shows apps" 'out_has "Slack"'
run "" update;                check "update explains both the .dmg and the folder way" 'out_has ".dmg" && out_has "install.sh"'

echo
echo "14. Safety: the sandbox guard"
run "" clean --external /Volumes/Nothing
check "a drive outside the sandbox is refused" '! out_has "Moved"'
check "osascript (dialogs) was never needed in Terminal mode" '[ ! -s "$ROOT/osascript.log" ] || ! grep -q "display dialog" "$ROOT/osascript.log"'

echo
echo "15. Preview mode also covers Remove and Tab completion"
mkbig "$H/.local/bin/sweepera" 2000
snapshot "$ROOT/before.txt"
run "yes\n" remove --dry-run
check "remove --dry-run moves nothing" 'out_has "PREVIEW ONLY" && exists "$H/.local/bin/sweepera" && exists "$L/Application Support/SweeperA"'
run "yes\n" completion --dry-run
check "completion --dry-run changes no file" 'out_has "PREVIEW ONLY" && ! grep -q "SweeperA" "$H/.zshrc" "$H/.bash_profile" 2> /dev/null'
snapshot "$ROOT/after.txt"
check "no file changed at all" 'cmp -s "$ROOT/before.txt" "$ROOT/after.txt"'

echo
echo "16. App mode (the requests the SweeperA window sends)"
# One request: the JSON answer goes to api.json, other text to api.err.
api() { RUNS=$((RUNS + 1)); LAST_KIND=api; "$SS_BASH" "$APP" api "$@" > "$ROOT/api.json" 2> "$ROOT/api.err"; echo $? > "$ROOT/api-rc.txt"; }
api_has() { grep -F -q -- "$1" "$ROOT/api.json"; }
# Strict JSON check, written in awk so it needs nothing extra on the Mac.
json_valid() {
    [ "$(awk 'END { print NR }' "$ROOT/api.json")" = "1" ] || return 1
    LC_ALL=C awk '
    function fail(m) { if (!bad) { bad = 1; msg = m " at character " pos }; return 0 }
    function ws() { while (pos <= len && index(" \t\r\n", substr(s, pos, 1))) pos++ }
    function value(   c) {
        ws(); c = substr(s, pos, 1)
        if (c == "{") return obj()
        if (c == "[") return arr()
        if (c == "\"") return str()
        if (c ~ /[-0-9]/) return num()
        if (substr(s, pos, 4) == "true" || substr(s, pos, 4) == "null") { pos += 4; return 1 }
        if (substr(s, pos, 5) == "false") { pos += 5; return 1 }
        return fail("unexpected text")
    }
    function str(   c) {
        pos++
        while (pos <= len) {
            c = substr(s, pos, 1)
            if (c == "\"") { pos++; return 1 }
            if (c == "\\") { pos++; c = substr(s, pos, 1)
                if (!index("\"\\/bfnrtu", c)) return fail("bad escape"); if (c == "u") pos += 4 }
            else if (index(CTL, c)) return fail("control character in a string")
            pos++
        }
        return fail("string not closed")
    }
    function num() {
        if (match(substr(s, pos), /^-?(0|[1-9][0-9]*)(\.[0-9]+)?([eE][-+]?[0-9]+)?/)) { pos += RLENGTH; return 1 }
        return fail("bad number")
    }
    function obj(   c) {
        pos++; ws()
        if (substr(s, pos, 1) == "}") { pos++; return 1 }
        while (1) {
            ws(); if (substr(s, pos, 1) != "\"") return fail("name expected")
            if (!str()) return 0
            ws(); if (substr(s, pos, 1) != ":") return fail("colon expected")
            pos++
            if (!value()) return 0
            ws(); c = substr(s, pos, 1); pos++
            if (c == "}") return 1
            if (c != ",") return fail("comma expected")
        }
    }
    function arr(   c) {
        pos++; ws()
        if (substr(s, pos, 1) == "]") { pos++; return 1 }
        while (1) {
            if (!value()) return 0
            ws(); c = substr(s, pos, 1); pos++
            if (c == "]") return 1
            if (c != ",") return fail("comma expected")
        }
    }
    { s = s $0 }
    END {
        for (i = 1; i < 32; i++) CTL = CTL sprintf("%c", i)
        len = length(s); pos = 1
        if (value()) { ws(); if (pos <= len) fail("extra text") }
        if (bad) { print "bad JSON: " msg > "/dev/stderr"; exit 1 }
    }' "$ROOT/api.json"
}
# The id of the group that lists this path (as shown, e.g. ~/Library/Caches/x).
group_of() {
    awk -v p="\"path\":\"$1\"" '{ n = split($0, part, "{\"id\":")
        for (i = 2; i <= n; i++) if (index(part[i], p)) { sub(/[^0-9].*/, "", part[i]); print part[i]; exit } }' "$ROOT/api.json"
}
all_groups() { grep -o '{"id":[0-9]*' "$ROOT/api.json" | sed 's/[^0-9]//g' | paste -s -d, -; }

mkbig "$L/Caches/com.example.apitest/blob" 30000
mkbig "$L/Caches/com.example.apikeep/blob" 30000
mkbig "$H/Movies/old-export.mov" 30000
mkbig "$H/Downloads/Café 日本.txt" 3000
mkapp "Api Tester" "com.example.apitester"
mkbig "$L/Caches/com.example.apitester/c" 9000

api info
check "info answers with one line of valid JSON" 'json_valid && api_has "\"ok\":true" && api_has "\"test\":true"'
api set-preview on
check "set-preview on is saved" 'api_has "\"preview\":true" && grep -q "^preview=on" "$L/Application Support/SweeperA/settings.txt"'
api scan clean
check "scan clean lists groups as valid JSON" 'json_valid && api_has "\"groups\":[{" && api_has "~/Library/Caches/com.example.apitest"'
check "scan clean leaves out protected and never-touch items" '! api_has "com.example.keepme" && ! api_has "onepassword" && ! api_has "Keychains"'
GID=$(group_of "~/Library/Caches/com.example.apitest"); ALL=$(all_groups)
check "the scan gives group numbers" '[ -n "$GID" ] && [ -n "$ALL" ]'
snapshot "$ROOT/before.txt"
api apply clean "$ALL" --confirmed
snapshot "$ROOT/after.txt"
check "Preview mode on: even a confirmed apply only previews" 'api_has "\"preview\":true" && cmp -s "$ROOT/before.txt" "$ROOT/after.txt"'
api set-preview off
api apply clean "$ALL"
snapshot "$ROOT/after.txt"
check "Preview mode off, no --confirmed: still only a preview" 'api_has "\"preview\":true" && cmp -s "$ROOT/before.txt" "$ROOT/after.txt"'
api apply clean "$GID" --confirmed
check "confirmed apply moves only the ticked group" 'api_has "\"moved\":" && in_trash "$L/Caches/com.example.apitest" && exists "$L/Caches/com.example.keepme"'
api apply clean "$GID" --confirmed
check "the same scan can't be used twice" 'api_has "\"ok\":false" && api_has "scan again"'
# A fresh cache, so the next scan has something in it (earlier parts cleaned the rest).
mkbig "$L/Caches/com.example.apitest2/blob" 30000
api scan clean
mv "$L/Application Support/SweeperA/app-session/clean/meta.tsv" "$ROOT/meta.tsv"
printf 'clean\t1000\n' > "$L/Application Support/SweeperA/app-session/clean/meta.tsv"
api apply clean "$(all_groups)" --confirmed
check "a scan older than an hour is refused" 'api_has "\"ok\":false" && api_has "more than an hour old"'
mv "$ROOT/meta.tsv" "$L/Application Support/SweeperA/app-session/clean/meta.tsv"
api apply clean "999999" --confirmed
check "group numbers that don't exist are ignored" 'api_has "\"ok\":false" && api_has "Nothing is ticked"'

api runs
RUN=$(grep -o '"name":"[0-9-]*\.tsv"' "$ROOT/api.json" | head -n 1 | sed 's/"name":"//; s/"$//')
check "runs lists the clean for Undo" 'json_valid && [ -n "$RUN" ]'
api undo "$RUN"
check "undo without --confirmed changes nothing" 'api_has "\"preview\":true" && in_trash "$L/Caches/com.example.apitest"'
api undo "$RUN" --confirmed
check "undo --confirmed puts it back" 'api_has "\"preview\":false" && exists "$L/Caches/com.example.apitest/blob"'
api undo "../../etc/passwd" --confirmed
check "undo refuses odd names" 'api_has "\"ok\":false"'

api apps
check "apps lists apps (not Apple's) and marks running ones" 'json_valid && api_has "\"name\":\"Api Tester\"" && ! api_has "com.apple.Safari" && api_has "\"name\":\"Google Chrome\""'
check "Chrome is marked as running" 'grep -q "\"name\":\"Google Chrome\"[^}]*\"running\":true" "$ROOT/api.json"'
api scan uninstall "$S/Applications/Api Tester.app"
check "scan uninstall lists the app and its files" 'json_valid && api_has "The app itself" && api_has "com.example.apitester"'
UGID=$(all_groups)
api apply uninstall "$UGID" --confirmed
check "uninstall moves the app to the Trash" 'gone "$S/Applications/Api Tester.app" && in_trash "$L/Caches/com.example.apitester"'
api scan uninstall "$S/Applications/Google Chrome.app"
check "a running app is skipped" 'api_has "\"skipRunning\":\"Google Chrome\"" && api_has "\"items\":0"'
api scan uninstall "$H/Documents/Important.psd"
check "only real apps from the list can be uninstalled" 'api_has "\"items\":0" && exists "$H/Documents/Important.psd"'
# Apps dragged onto the window: also from Downloads, never Apple's, helpers or other drives.
mkapp "Dropped Tool" "com.example.droppedtool" "$H/Downloads"
mkbig "$L/Caches/com.example.droppedtool/c" 9000
api scan uninstall "$H/Downloads/Dropped Tool.app/"
check "a dropped app from Downloads is found with its files" 'json_valid && api_has "The app itself" && api_has "com.example.droppedtool"'
api apply uninstall "$(all_groups)" --confirmed
check "the dropped app and its files go to the Trash" 'gone "$H/Downloads/Dropped Tool.app" && in_trash "$L/Caches/com.example.droppedtool"'
mkapp "Vendor Helper" "com.example.vendorhelper" "$L/Application Support/Vendor"
api scan uninstall "$L/Application Support/Vendor/Vendor Helper.app"
check "a dropped helper inside Library is refused" 'api_has "\"items\":0" && api_has "belongs to another app" && exists "$L/Application Support/Vendor/Vendor Helper.app"'
api scan uninstall "$S/Applications/Safari.app"
check "dropping Apple's Safari is refused" 'api_has "\"items\":0" && api_has "part of macOS" && exists "$S/Applications/Safari.app"'
mkapp "On A Drive" "com.example.onadrive" "$ROOT/Volumes/Backup"
api scan uninstall "$ROOT/Volumes/Backup/On A Drive.app"
check "a dropped app on another drive is refused" 'api_has "\"items\":0" && api_has "home folder" && exists "$ROOT/Volumes/Backup/On A Drive.app"'

api analyze "$H"
check "analyze lists the home folder as valid JSON" 'json_valid && api_has "\"name\":\"Movies\""'
check "important folders are marked as not movable" 'grep -q "\"name\":\"Library\"[^}]*\"canTrash\":false" "$ROOT/api.json"'
api analyze "$H/Downloads"
check "names in any language come through" 'json_valid && api_has "Café 日本.txt"'
api analyze /
check "analyze refuses folders outside the sandbox (test mode)" 'api_has "\"ok\":false"'
api trash-path "$H/Library"
check "trash-path refuses important folders" 'api_has "\"ok\":false" && exists "$H/Library"'
api trash-path "$H/Movies/old-export.mov"
check "trash-path without --confirmed only previews" 'api_has "\"preview\":true" && exists "$H/Movies/old-export.mov"'
api trash-path "$H/Movies/old-export.mov" --confirmed
check "trash-path --confirmed moves it to the Trash" 'api_has "\"moved\":1" && in_trash "$H/Movies/old-export.mov"'

# Leftovers of apps deleted earlier (the card on the Apps page).
mkbig "$L/Caches/com.ghostvendor.ghostapp/c" 6000; oldtree "$L/Caches/com.ghostvendor.ghostapp"
mkbig "$L/Preferences/com.ghostvendor.ghostapp.plist" 2000; old "$L/Preferences/com.ghostvendor.ghostapp.plist"
mkapp "Kept Tool" "com.example.kepttool"
mkbig "$L/Caches/com.example.kepttool/c" 3000; oldtree "$L/Caches/com.example.kepttool"
api scan leftovers
check "leftovers finds files of a deleted app, one row per maker, unticked" 'json_valid && api_has "com.ghostvendor.ghostapp.plist" && grep -q "\"label\":\"Ghostvendor\"[^}]*\"on\":false" "$ROOT/api.json"'
check "leftovers never lists files of an app that is still there" '! api_has "com.example.kepttool"'
api apply leftovers "$(all_groups)" --confirmed
check "ticked leftovers go to the Trash" 'api_has "\"moved\":" && in_trash "$L/Caches/com.ghostvendor.ghostapp" && exists "$L/Caches/com.example.kepttool/c"'

# The Files page: every file of a folder, sorted by type.
W="$H/Work"
mkbig "$W/clip.mov" 20000
mkbig "$W/Reel.prproj" 9000
mkbig "$W/Adobe Premiere Pro Auto-Save/Reel--1.prproj" 8000
mkbig "$W/Peak Files/a.mov 48000.pek" 7000
mkbig "$W/song.wav" 6000
mkbig "$W/notes.pdf" 3000
mkbig "$W/mystery" 1000
mkbig "$W/thing.xyz" 1000
mkbig "$W/.hidden.mov" 1000
api files "$W"
check "files sorts a folder by type, as valid JSON" 'json_valid && api_has "\"video\":{\"count\":1," && api_has "\"project\":{\"count\":1," && api_has "\"audio\":{\"count\":1,"'
check "files marks auto-saves and peak files" 'grep -q "Reel--1.prproj\",[^}]*\"c\":\"other\",\"g\":\"autosave\"" "$ROOT/api.json" && grep -q "48000.pek\",[^}]*\"g\":\"peak\"" "$ROOT/api.json"'
check "files marks unknown types and names without an extension" 'grep -q "thing.xyz\",[^}]*\"g\":\"unknown\"" "$ROOT/api.json" && grep -q "/mystery\",[^}]*\"g\":\"noext\"" "$ROOT/api.json"'
check "files gives size and dates, and leaves out hidden files" 'grep -q "clip.mov\",\"s\":20000,\"b\":[0-9]*,\"m\":[1-9][0-9]*," "$ROOT/api.json" && ! api_has ".hidden.mov"'
check "files lists the biggest first" 'grep -o "\"files\":\[{\"p\":\"[^\"]*\"" "$ROOT/api.json" | grep -q "clip.mov"'
api files /
check "files refuses the whole disk" 'api_has "\"ok\":false"'
api files /etc
check "files refuses folders outside the sandbox (test mode)" 'api_has "\"ok\":false"'
api trash-path "$W/song.wav" "$W/notes.pdf"
check "trash-path never moves two paths at once" 'api_has "\"ok\":false" && exists "$W/song.wav" && exists "$W/notes.pdf"'
api trash-files "$W/song.wav" "$W/notes.pdf"
check "trash-files without --confirmed only previews" 'json_valid && api_has "\"preview\":true" && api_has "\"items\":2" && exists "$W/song.wav"'
api trash-files "$W/song.wav" "$H/Library" "$W/notes.pdf" "$W/gone.txt" --confirmed
check "trash-files moves the files, leaves out important folders" 'api_has "\"moved\":2" && in_trash "$W/song.wav" && in_trash "$W/notes.pdf" && exists "$H/Library" && api_has "Left out" && api_has "Not there any more"'
api runs
RUN=$(grep -o '"name":"[0-9-]*\.tsv"' "$ROOT/api.json" | head -n 1 | sed 's/"name":"//; s/"$//')
api undo "$RUN" --confirmed
check "Undo puts the files back" 'exists "$W/song.wav" && exists "$W/notes.pdf"'

api status
check "status answers with valid JSON" 'json_valid && api_has "\"health\":"'
api optimize-list
check "optimize-list lists tasks" 'json_valid && api_has "\"tasks\":[{"'
api optimize-run dns
check "optimize-run without --confirmed only previews" 'api_has "\"preview\":true"'
api scan "$(printf 'odd"name\\with\ttab')"
check "odd text is escaped into valid JSON" 'json_valid && api_has "odd\\\"name\\\\with\\ttab"'
api nonsense
check "unknown requests get a clear error" 'json_valid && api_has "\"ok\":false"'
check "the JSON answer is never mixed with other text" '[ "$(awk "END { print NR }" "$ROOT/api.json")" = "1" ]'

mkbig "$H/.Trash/my own file.txt" 2000
api trash-folders
check "trash-folders lists SweeperA's folders in the Trash" 'json_valid && api_has "\"folders\":[{"'
api empty-trash
check "empty-trash without --confirmed deletes nothing" 'json_valid && api_has "\"preview\":true" && ls -d "$H/.Trash/SweeperA "* > /dev/null 2>&1'
api set-preview on
api empty-trash --confirmed
check "Preview mode on: empty-trash --confirmed deletes nothing" 'api_has "\"preview\":true" && ls -d "$H/.Trash/SweeperA "* > /dev/null 2>&1'
api set-preview off
api empty-trash --confirmed
check "empty-trash --confirmed deletes only SweeperA's folders" 'json_valid && api_has "\"preview\":false" && ! ls -d "$H/.Trash/SweeperA "* > /dev/null 2>&1 && exists "$H/.Trash/my own file.txt"'
api set-preview on

echo
echo "Result: $PASS passed, $FAIL failed."
[ "$FAIL" -eq 0 ] || { printf 'Failed:%s\n' "$FAILED"; echo "Last output:"; tail -n 40 "$ROOT/last-output.txt"; exit 1; }
