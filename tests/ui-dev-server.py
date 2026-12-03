#!/usr/bin/env python3
"""SweeperA window test server.

Shows ui/app.html in a normal web browser and connects it to the real
sweepera script, running in TEST MODE against a FAKE Mac that is built in a
new sandbox folder (tests/fake-mac.sh). Your real files are never used:
SweeperA's test mode refuses any path outside the sandbox.

The server listens on this computer only (127.0.0.1). The sandbox folder is
deleted when you stop the server (Ctrl+C).

Run:   python3 tests/ui-dev-server.py      then open  http://127.0.0.1:8765/
       (on Windows, Git Bash must be installed; use "python" instead of "python3")
"""
import argparse
import json
import os
import shutil
import subprocess
import sys
import tempfile
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

HERE = os.path.dirname(os.path.abspath(__file__))
TOP = os.path.dirname(HERE)
UI = os.path.join(TOP, "ui")
PAGES = {"/app.html": "app.html"}


def find_bash():
    if os.name != "nt":
        return "/bin/bash"
    for p in (r"C:\Program Files\Git\bin\bash.exe", r"C:\Program Files (x86)\Git\bin\bash.exe"):
        if os.path.exists(p):
            return p
    git = shutil.which("git")
    if git:
        p = os.path.join(os.path.dirname(os.path.dirname(git)), "bin", "bash.exe")
        if os.path.exists(p):
            return p
    sys.exit("Git Bash was not found. Install Git for Windows first.")


BASH = find_bash()

# Builds the fake Mac, plus a few bigger files and stand-ins for the Status
# screen, then prints the sandbox path (twice: bash form, then Windows form).
BUILD = r'''
set -e
BASE="$1"; T="$2"
if command -v cygpath > /dev/null 2>&1; then BASE=$(cygpath -u "$BASE"); T=$(cygpath -u "$T"); fi
ROOT=$(mktemp -d "$BASE/sweepera-sandbox.XXXXXX")
. "$T/fake-mac.sh" > /dev/null
mkbig "$H/Movies/Exports/wedding-final-v3.mov" 6000000
mkbig "$H/Movies/Exports/brand-film-draft.mov" 3500000
mkbig "$H/Movies/Proxies/A001_C003.mov" 2500000
mkbig "$H/Pictures/Shoots/2026-10/raw-0001.cr3" 900000
mkbig "$H/Documents/Client work/brochure.indd" 400000
# Sample work files for the Files page (one of each kind, plus editor leftovers).
mkbig "$H/Movies/Client Reels/Reel 2026.prproj" 1800000
mkbig "$H/Movies/Client Reels/Adobe Premiere Pro Auto-Save/Reel 2026--12-01_10-31-07.prproj" 1700000; old "$H/Movies/Client Reels/Adobe Premiere Pro Auto-Save/Reel 2026--12-01_10-31-07.prproj"
mkbig "$H/Movies/Client Reels/Peak Files/interview_A.mov 48000.pek" 640000
mkbig "$H/Movies/Client Reels/Title Motion.aep" 2300000
mkbig "$H/Movies/Client Reels/Grade v2.drp" 350000
mkbig "$H/Movies/Client Reels/Adobe Premiere Pro Video Previews/Reel.PRV/Rendered - 1.mov" 3200000
mkbig "$H/Music/Score/main-theme.wav" 4100000
mkbig "$H/Music/Score/voice-over take 3.mp3" 1300000
mkbig "$H/Pictures/Brand/logo-final.ai" 780000
mkbig "$H/Pictures/Brand/poster.png" 520000
mkbig "$H/Documents/Invoices/Invoice 0042.pdf" 95000
mkbig "$H/Documents/old-backup.bak" 210000; old "$H/Documents/old-backup.bak"
mkbig "$H/Documents/mystery-file" 64000
mkbig "$H/Library/Caches/com.example.bigcache/blob" 1500000
mkbig "$H/Library/Application Support/Adobe/Common/Media Cache Files/clip2.cfa" 2200000
mkbig "$H/Downloads/old-plugin-installer.dmg" 1200000; old "$H/Downloads/old-plugin-installer.dmg"
mkapp "DaVinci Resolve" "com.blackmagic-design.DaVinciResolve"; mkbig "$S/Applications/DaVinci Resolve.app/Contents/Resources/big" 3000000
mkapp "HandBrake" "fr.handbrake.HandBrake"; mkbig "$L/Caches/fr.handbrake.HandBrake/c" 60000
mkapp "Old Font Manager" "com.example.fontmanager"; mkbig "$L/Application Support/com.example.fontmanager/db" 90000
cat > "$STUB/sysctl" << 'EOF'
#!/bin/bash
case "$2" in
    hw.model) echo "Mac14,10" ;; machdep.cpu.brand_string) echo "Apple M2 Pro" ;; hw.ncpu) echo 10 ;;
    kern.boottime) echo "{ sec = $(( $(date +%s) - 535000 )), usec = 0 }" ;; vm.loadavg) echo "{ 1.82 2.10 1.97 }" ;;
    hw.memsize) echo 34359738368 ;; *) exit 1 ;;
esac
EOF
cat > "$STUB/top" << 'EOF'
#!/bin/bash
echo "CPU usage: 9.1% user, 6.4% sys, $(( 70 + RANDOM % 25 )).2% idle"
EOF
cat > "$STUB/vm_stat" << 'EOF'
#!/bin/bash
printf 'Mach Virtual Memory Statistics: (page size of 16384 bytes)\nPages active:   780000.\nPages wired down:   310000.\nPages occupied by compressor:   260000.\n'
EOF
cat > "$STUB/pmset" << 'EOF'
#!/bin/bash
printf "Now drawing from 'AC Power'\n -InternalBattery-0 (id=4653155)\t80%%; charging; 1:12 remaining present: true\n"
EOF
cat > "$STUB/ioreg" << 'EOF'
#!/bin/bash
echo '    "CycleCount" = 312'
EOF
cat > "$STUB/ps" << 'EOF'
#!/bin/bash
case "$*" in
    *pcpu*) printf ' 38.2 6400000 /Applications/Adobe Premiere Pro 2026/Adobe Premiere Pro 2026.app/Contents/MacOS/Adobe Premiere Pro 2026\n 12.4 3500000 /Applications/Google Chrome.app/Contents/MacOS/Google Chrome\n  6.1  900000 /System/Library/PrivateFrameworks/SkyLight.framework/Resources/WindowServer\n  2.3  600000 /Applications/Spotify.app/Contents/MacOS/Spotify\n' ;;
    *) cat "$SWEEPERA_TEST_ROOT/ps.txt" 2> /dev/null ;;
esac
EOF
chmod +x "$STUB"/*
printf '%s\n' "$ROOT"
cygpath -w "$ROOT" 2> /dev/null || printf '%s\n' "$ROOT"
'''

# Runs one request against the sandbox, exactly like the Mac app does.
RUN = r'''
ROOT="$SS_DEV_ROOT"
case "$ROOT" in */sweepera-sandbox.*) ;; *) echo "no sandbox" >&2; exit 2 ;; esac
export HOME="$ROOT/home" SWEEPERA_TEST=1 SWEEPERA_TEST_ROOT="$ROOT" TMPDIR="$ROOT/tmp" PATH="$ROOT/stubs:$PATH"
exec bash "$SS_DEV_APP" api "$@"
'''


def bash_path(p):
    out = subprocess.run([BASH, "-c", 'command -v cygpath > /dev/null && cygpath -u "$1" || printf "%s" "$1"', "_", p],
                         capture_output=True, text=True)
    return out.stdout.strip() or p


class Handler(BaseHTTPRequestHandler):
    server_version = "SweeperATest/1"

    def log_message(self, fmt, *args):
        sys.stderr.write("  " + (fmt % args) + "\n")

    def send(self, code, body, ctype):
        data = body.encode("utf-8") if isinstance(body, str) else body
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        path = self.path.split("?")[0]
        if path == "/":
            self.send_response(302)
            self.send_header("Location", "/app.html")
            self.end_headers()
            return
        name = PAGES.get(path)
        if not name:
            return self.send(404, "not found", "text/plain")
        with open(os.path.join(UI, name), "rb") as f:
            self.send(200, f.read(), "text/html; charset=utf-8")

    def do_POST(self):
        if self.path.split("?")[0] != "/api":
            return self.send(404, "not found", "text/plain")
        try:
            length = int(self.headers.get("Content-Length", "0"))
            req = json.loads(self.rfile.read(min(length, 1_000_000)) or b"{}")
            args = req.get("args")
            if not isinstance(args, list) or not args or len(args) > 1000 or \
                    not all(isinstance(a, str) and len(a) <= 4096 for a in args) or \
                    sum(len(a.encode()) for a in args) > 262144:
                raise ValueError("bad request")
        except Exception as e:  # noqa: BLE001
            return self.send(400, json.dumps({"code": 2, "out": "", "err": str(e)}), "application/json")
        env = dict(os.environ, SS_DEV_ROOT=self.server.root, SS_DEV_APP=self.server.app, LANG="en_US.UTF-8")
        try:
            p = subprocess.run([BASH, "-c", RUN, "_"] + args, env=env, capture_output=True, timeout=900)
            res = {"code": p.returncode, "out": p.stdout.decode("utf-8", "replace"), "err": p.stderr.decode("utf-8", "replace")[-4000:]}
        except subprocess.TimeoutExpired:
            res = {"code": 124, "out": "", "err": "timed out"}
        self.send(200, json.dumps(res), "application/json")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--port", type=int, default=8765)
    ap.add_argument("--base", default=tempfile.gettempdir(), help="folder for the sandbox (default: the temp folder)")
    a = ap.parse_args()
    b = subprocess.run([BASH, "-c", BUILD, "_", a.base, HERE], capture_output=True, text=True)
    lines = b.stdout.strip().splitlines()
    if b.returncode != 0 or len(lines) < 2 or "sweepera-sandbox." not in lines[0]:
        sys.exit("Could not build the fake Mac:\n" + b.stderr)
    root, root_win = lines[0], lines[1]
    srv = ThreadingHTTPServer(("127.0.0.1", a.port), Handler)
    srv.root = root
    srv.app = bash_path(os.path.join(TOP, "sweepera"))
    print(f"Fake Mac sandbox: {root_win}")
    print(f"Open http://127.0.0.1:{a.port}/  (Ctrl+C stops the server and deletes the sandbox)")
    sys.stdout.flush()
    try:
        srv.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        srv.server_close()
        if "sweepera-sandbox." in os.path.basename(root_win.rstrip("\\/")):
            shutil.rmtree(root_win, ignore_errors=True)


if __name__ == "__main__":
    main()
