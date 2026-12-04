# SweeperA

*Designed by Adithya.G*

A careful cleaner for your Mac. It finds caches, logs, old installers and leftovers of deleted apps, **shows you the list and the size first**, lets you untick anything, asks you to confirm, and then **moves everything to the Trash** (never deletes it for good). Changed your mind? **Undo** puts it all back.

It does the same jobs as Mole (a free, open-source Mac cleaner), but it is written from scratch and built to be safer. See FEATURES.md for the full list of Mole's commands and what SweeperA does with each.

> **Status: no person has tried it on a real Mac yet.** It passes 132 automatic tests in a fake "Mac" sandbox, both on a Windows PC and on one of GitHub's real Macs, and GitHub's Mac builds the app and the .dmg. The app window was clicked through in a browser against the fake Mac. But **nobody has opened the app on a real Mac**, and Finder, passwords and permissions have never been used. Please follow **"How to test it safely"** below before you trust it with real cleaning.

---

## Do you even need SweeperA? (honest answer)

**For your own Mac only:** maybe not. Mole is free, popular and well looked after. If you are happy typing in Terminal, install it and always run `mo clean --dry-run` first (that shows what it would delete without deleting). The catch: Mole's Clean, Purge and Installer commands **delete for good**. There is no Trash and no undo.

**SweeperA makes sense if you want:**
- **Trash + Undo** instead of permanent delete.
- **An app with windows and buttons**, not only Terminal.
- **Something to sell.** You can't sell Mole under its name, and selling a changed copy of Mole means it must stay open (GPL). SweeperA is your own code. See LICENSE-NOTES.md.
- **Extra care for video work:** Premiere, After Effects, DaVinci Resolve, Final Cut Pro and browser caches are skipped while those apps are open.

**Terminal tool or Mac app?** For you: **the app.** SweeperA is both. One engine (the `sweepera` file) does all the work and all the safety checks. You can use it from Terminal, or open the **SweeperA app**: one window in Apple's own style (Light, Dark, or Auto to follow your Mac), with a sidebar on the left (Clean, Apps, Optimize, Analyze, Files, Status, Undo), a big **Scan my Mac** button, tick lists and a disk map. The window is a web page (`ui/app.html`) shown by a very small Mac program (`app/main.swift`). That program only passes your clicks to the engine; it can't move or delete anything by itself. You build the app once on your Mac with `bash make-app.sh` (it needs Apple's free Command Line Tools; see Install).

---

## What SweeperA promises

- **Shows first, asks always.** Every command shows what it found and how much space that is. Nothing moves until you confirm. In Terminal you must type the word `yes`. In the app you must click the action button in the question window (for example **Move to Trash**).
- **Preview mode is ON at the start.** The app only *shows* what it would do until you turn preview mode off (the **Preview mode** switch at the bottom of the sidebar; it asks first).
- **Trash, not delete.** Everything goes to one folder in your Trash per run, named like `SweeperA 2026-12-02 14.30.05`. Things from an external drive go to that drive's own Trash.
- **Undo.** Every run's moved items can be put back where they were (the few exceptions are listed under "The Trash, Undo and Empty Trash" below).
- **Hands off your stuff.** Clean never touches your Documents, Photos, Mail, Keychains or password managers. Skips anything belonging to an app that is open right now. Never follows shortcuts (symlinks). Never touches macOS's own system databases.
- **Asks before using your password.** In Clean and Uninstall, items that need the administrator password start **unticked**. A few Optimize tasks need it too: they say "needs your password" in their name. When the password is needed, macOS asks in its own window. Cancel, and those items are simply skipped.
- **Your own "never touch" list** (Protected list).
- The only thing that frees space for good is **Empty Trash**, and only after you confirm it (in Terminal: type `yes`). It empties only SweeperA's own Trash folders, not the rest of your Trash.

---

## Install (on your Mac)

1. Copy the whole `SweeperA` folder to your Mac (for example into Downloads).
2. Open **Terminal** (press Cmd + Space, type `Terminal`, press Return).
3. **Get Apple's Command Line Tools** (free, once; needed to build the app window). Type this and press Return:

   ```
   xcode-select --install
   ```

   A small Apple window opens: click **Install** and wait until it says it's done (it downloads about 1 GB). If Terminal says they are *already installed*, that's fine: go on.
4. Type `cd ` (with a space after it), drag the SweeperA folder into the Terminal window, and press Return.
5. Type this and press Return:

   ```
   bash install.sh
   ```

6. Answer the two questions with `yes` or `no`:
   - **Add to PATH?** Say `yes` if you want to type `sweepera` in Terminal. It adds 3 lines to a settings file called `~/.zshrc` and keeps a backup of the old one first.
   - **Make the app?** Say `yes` to get **SweeperA** in your Applications folder (or in the Applications folder inside your home folder, if the main one isn't writable). This builds the app window (it takes about a minute). It needs the Command Line Tools from step 3; if they are missing, it doesn't ask and tells you how to get them.

The installer needs no password and deletes nothing (an older SweeperA app goes to the Trash). Run it again any time to update SweeperA.

Just want the app, without installing anything else? Run `bash make-app.sh` instead. It makes `build/SweeperA.app` inside the SweeperA folder; double-click it there, or drag it to Applications.

Got SweeperA as a `.dmg` instead? Double-click it and drag SweeperA onto **Applications**. (To make that .dmg yourself, see "Make a .dmg to sell" below.)

### The first time you open the app

- Because the installer builds the app on your own Mac, you should **not** see the "unidentified developer" warning. If you do: right-click the app, choose **Open**, then **Open** again.
- macOS may ask **"SweeperA wants access to control Finder"**. Click **OK**. SweeperA uses Finder to move a few hard items to the Trash and for Empty Trash.
- macOS may ask for access to **Downloads**, **Desktop** or **Documents** (for example when looking for old installers). Click **Allow**. If you click **Don't Allow**, SweeperA just skips those folders.
- **Full Disk Access (optional).** macOS hides some cache folders (for example Safari's and some sandboxed apps') even from cleaners. Without Full Disk Access, SweeperA skips them and the Clean tab shows a note with a **Give it Full Disk Access** link that opens the right page of System Settings. There, turn on SweeperA (or click **+** and choose it), then quit and reopen SweeperA. If you use it from Terminal, give Terminal the access instead. You can leave this off.

---

## Using the app

Double-click **SweeperA**. One window opens. The sidebar on the left has the seven sections. At the bottom of the sidebar, **Light / Dark / Auto** sets SweeperA's look: Light and Dark stay that way, Auto follows your Mac. SweeperA remembers your choice. At the bottom of the sidebar, the **Preview mode** switch is green while preview mode is on, and the top of the window says "Preview mode · nothing moves".

**The rocket.** When you move things to the Trash, the items you ticked fly into a little rocket. When they are all in the Trash, the rocket lifts off into space. Its length depends on how much you move: a few megabytes take about a second, and many gigabytes take about 5 seconds at most. In preview mode nothing moves, so the rocket stays on the pad. Undo runs it backwards: the rocket lands and the files fly back out. If your Mac is set to **Reduce motion** (System Settings > Accessibility > Display), the rocket stands still and you don't wait for it.

**After a move.** There is no Undo pop-up. A short note says how much went to the Trash, and **Undo** in the sidebar glows for a few seconds and keeps a small blue dot until you open it. That is where you put things back. A message only appears if something could not be moved.

| Tab | What it does |
|---|---|
| **Clean** | Press **Scan my Mac**. It finds caches, logs, temporary files and leftovers that apps make again by themselves, and shows them in groups with sizes. Untick what you want to keep, then press the button at the bottom. Under the Scan button, **Installer files** finds old `.dmg`, `.pkg` and `.zip` installers in Downloads, Desktop and similar places (files from the last day, and files in Documents, start unticked; a `.dmg` is not always an installer, so check the list), and **Build folders** finds big rebuildable folders in coding projects, like `node_modules` (not useful if you don't code). |
| **Apps** | Your apps (sort them by size, name or last use), with the ones that are open right now marked. Tick apps to uninstall: SweeperA lists each app plus its settings, caches and helpers, and you can untick any of those. Safari, Finder, System Settings, App Store and macOS's built-in apps are never offered. Apple apps you downloaded yourself (iMovie, GarageBand, Final Cut Pro) can be removed, so pick carefully. Below the list is a big **Drag apps here** box: drop an app on it, or press its **+** (or the small + at the top) to choose apps in Finder. If apps you deleted earlier left files behind, a card at the top says so: see "Leftovers of deleted apps" below. |
| **Optimize** | Small repairs: refreshes Finder previews and the DNS cache, clears damaged settings files, shrinks some system databases, can rebuild Spotlight. Shows a tick list first. Anything it removes goes to the Trash; tasks that say "needs your password" ask for it in macOS's own window. |
| **Analyze** | A map of what fills your disk, biggest first. Double-click a folder to go inside. Pick something to **Show in Finder** or **Move to Trash** (it asks first; protected things can't be moved). **Old downloads** and **Big files** make tick lists of those. |
| **Files** | Every file in your home folder (or a folder you choose), sorted by type: **Video**, **Audio**, **Images**, **Projects** (Premiere Pro, After Effects, DaVinci Resolve, Photoshop, Illustrator, InDesign, Final Cut Pro, Audition, Blender and many more), **Documents**, **Archives**, and **Unknown & previews** (render previews, peak files, proxies, media cache, auto-saves, backups, unfinished downloads, and types SweeperA doesn't know). Each file shows a small picture (on the Mac, a real preview where macOS has one, otherwise the app's badge, like **Pr** or **Ae**), its type, and when it was **created** and last **modified**. Biggest first; sort by **Size**, **Modified**, **Created** or **Type**, small-to-big or big-to-small (click the button next to it, or a column title). Search by name. Tick files and press the button to move them to the Trash (it asks first, and warns you about project files and auto-saves). Double-click a file to show it in Finder. Hidden files, Library, apps and coding folders are left out. Each type lists its 300 biggest files; choose a smaller folder to see every one. |
| **Status** | CPU, memory, disk and battery at a glance, plus the busiest apps. Updates every few seconds. Changes nothing. |
| **Undo** | Every past run. **Put back** moves a run's items back where they were. **Empty SweeperA's Trash folders…** frees the space for real: it lists the folders and sizes first, and only empties SweeperA's own folders. |
| **Preview mode** switch | While preview is ON (the default), nothing is moved to the Trash, deleted or changed: every button only shows what it would do. (Put back still works, because it only puts things back.) Click it to turn preview OFF; it asks you first. Click again to turn it back ON. It is at the bottom of the sidebar. |

**Drag an app onto SweeperA.** Drag any app from Finder onto the SweeperA window, or onto SweeperA's icon in the Dock (or right-click the app > **Open With** > **SweeperA**). SweeperA opens the Apps tab with just that app and every file it left behind (settings, caches, app data), and asks "Uninstall …?" before anything moves. Untick anything you want to keep. This also works for apps that are not in Applications, for example one still sitting in Downloads. SweeperA refuses Apple's own apps, itself, helper apps inside another app or inside Library, apps outside Applications and your home folder (for example on another drive or an open disk image), and apps that are open right now (quit them first). Dropping an app never opens it, and double-clicking apps still opens them as usual.

**Leftovers of deleted apps.** If you deleted apps earlier (for example by dragging them to the Trash yourself), their settings and caches often stay behind. The Apps tab looks for these by itself and, when it finds some, shows a card at the top: "You deleted some apps earlier, but … they left are still on your Mac. Do you want to delete them too?" Press **Review Leftovers** to see them, one row per app maker. Nothing is ticked at first: tick what you want gone. Files of apps you still have are never listed, and files changed in the last 30 days are left alone.

A few extras are only in Terminal for now: History, cleaning an external drive, the Protected list, Purge's project folders, Touch ID for Terminal, Slim apps, Tab completion, Update and Remove SweeperA.

## Using it from Terminal

If you said `yes` to PATH, open a **new** Terminal window and type `sweepera`. Otherwise type `~/.local/bin/sweepera`.

| Type this | What happens |
|---|---|
| `sweepera` | Opens SweeperA's menu in Terminal (it also has the extras listed above). |
| `sweepera clean --dry-run` | Shows what Clean would move. **Changes nothing.** The full list is saved to `~/Library/Logs/SweeperA/last-preview.txt`. |
| `sweepera clean` | Shows the list, you untick, type `yes`, and it moves to the Trash. |
| `sweepera clean --external /Volumes/MyDrive` | Removes hidden Mac clutter (`.DS_Store`, `._` files, `.TemporaryItems`) from an external drive. Your footage and project files are never touched. |
| `sweepera uninstall "App Name"` | Uninstalls one app (or leave the name out to choose from a list). |
| `sweepera installer` / `purge` / `analyze` / `status` / `optimize` | Same as the menu items above. |
| `sweepera undo --last` | Puts back everything the last run moved. |
| `sweepera history` | What SweeperA moved, and when. |
| `sweepera empty-trash` | Empties SweeperA's own Trash folders (asks for `yes`). |
| `sweepera protect` | Your "never touch" list. |
| `sweepera help` | All commands. Add `--help` to any command for details, e.g. `sweepera clean --help`. |

Add `--dry-run` (or `-n`) to **any** command to preview it without changing anything.

---

## The Trash, Undo and Empty Trash

- Each run makes **one** folder in your Trash, for example `SweeperA 2026-12-02 14.30.05`. Inside, `Home` holds things from your home folder and `Computer` holds things from the rest of the Mac. So it is easy to see what came from where.
- **Undo** reads a list SweeperA saved during that run and moves each item back. It never overwrites a file that is already there again.
- If a run had to ask **Finder** to move something (rare), Undo can't move that one back. Open the Trash, find it, right-click, **Put Back**.
- Undo can't reverse **Slim**: the slimmed app now sits where the original was. To go back, drag the slimmed app to the Trash, then open that run's `SweeperA <date>` folder in the Trash and drag the original app back to Applications.
- Undo can't reverse **Optimize's** refreshes (DNS cache, Spotlight, and so on) or its database shrinking. For each database it shrinks, Optimize first puts an untouched copy in that run's Trash folder.
- Moving to the Trash doesn't free space yet. That's on purpose: you can check your apps still work first. When happy, use **Empty Trash** in SweeperA (only its own folders: it lists them and their size first) or Finder's Empty Trash (everything).
- SweeperA's Empty Trash only empties folders in your main Trash. Things it moved from an **external drive** sit in that drive's own Trash; Finder's Empty Trash empties those.

## The Protected list

Things on this list are never shown and never touched, in the app window too. Open it in Terminal with `sweepera protect`. You can add a folder or a name (for example an app's cache you want to keep). It is a plain text file at `~/Library/Application Support/SweeperA/protected.txt`.

---

## How to test it safely on your Mac

Do these in order. Stop at any step that looks wrong and send me (or whoever helps you) what you saw.

1. **Have a backup.** Let Time Machine finish a backup first. (Good habit before any cleaner.)
2. **Run the test kit** (uses a fake Mac in a temporary folder; it can't touch your real files):

   ```
   bash tests/run-tests.sh
   ```

   It should end with `Result: 132 passed, 0 failed.` (GitHub's Mac gets the same result.)
3. **Install** (see above), or open the .dmg and drag SweeperA to Applications. If building the app fails, copy everything Terminal printed and send it to whoever helps you: so far the small Mac program has only been built on GitHub's Mac, so your Mac's version of Apple's tools may need a small fix. Nothing on your Mac is changed when the build fails.
4. **Preview a clean** (changes nothing):

   ```
   ~/.local/bin/sweepera clean --dry-run
   ```

   Read the list. Does anything look like your work? If yes, **stop** and add it to the Protected list (`~/.local/bin/sweepera protect`). Then open `~/Library/Logs/SweeperA/last-preview.txt` to see every single file.
5. **Open the app.** Check the **Preview mode** switch at the bottom of the sidebar is on (green). Press **Scan my Mac**, look at the groups, press the button at the bottom. A "Preview finished" message should appear and nothing should move (check the Trash). Click through the other sections too: Apps, Optimize (press its button: it only shows the tasks), Analyze, Files (press **Sort My Home Folder**; it only looks), Status, Undo. Try **Light**, **Dark** and **Auto** at the bottom of the sidebar. Then, still in preview mode, drag an app you don't need onto the SweeperA window: it should show that app and its files and ask first. Press **Show Preview**; nothing should move.
6. **A small real clean.** Click the **Preview mode** button and confirm, to turn preview **OFF**. In Clean, press **Scan my Mac**, untick everything except one harmless group (for example "Saved window states" or a browser cache with that browser closed), press the button at the bottom and confirm.
7. Open the **Trash**: you should see a `SweeperA <date>` folder with those items. Use your Mac normally for a day.
8. **Try Undo:** in the **Undo** tab, press **Put back** on that run (or type `sweepera undo --last` in Terminal). The items should be back and the Trash folder gone.
9. Only after all that, use it for real. Keep **Empty SweeperA's Trash folders** for later, when you are sure everything works.

---

## What was tested, and what wasn't

**Tested for real (in a fake-Mac sandbox, 132 automatic checks, all pass on a Windows PC and on one of GitHub's real Macs):**
- **On GitHub's Macs**, using the Mac's own built-in bash: all 132 checks pass (the latest run was on macOS 15 with an Intel chip, because no Apple-chip Mac was free; earlier versions of the tests also passed on macOS 26 with Apple Silicon). The app's small Mac program (`app/main.swift`) compiles for both Apple Silicon and Intel Macs, and `make-dmg.sh` makes the real .dmg with the real Mac tools.
- A preview (`--dry-run`) changes nothing. Answering "no" changes nothing.
- A real clean moves only what was ticked, into one `SweeperA <date>` folder in the Trash, and **Undo** puts it all back.
- Caches of apps that are open (Chrome in the test) are skipped. The Protected list, password manager caches, Keychains, Mail and Documents are never touched.
- Installers: old `.dmg` moved, a fresh `.pkg` kept, an old `.dmg` in Documents kept (unticked). Purge: a real project's `node_modules` moved, a look-alike folder with no project kept.
- Uninstall moves the app and its leftovers. Safari (an Apple app) is never offered.
- Leftovers of deleted apps: files of an app that is gone are found, one row per maker, unticked; files of an app that is still there are never listed; ticked ones move to the Trash.
- Files: a folder is sorted into video, audio, projects and so on; auto-saves, peak files, unknown types and files without an extension are marked; sizes and dates come through; hidden files are left out; biggest first. Moving several files at once previews first, leaves out important folders and missing files, and Undo puts them back.
- An app dragged in from Downloads is found with its leftovers and moves to the Trash with them. Dragging in Safari, a helper app inside Library, or an app on another drive is refused, and those stay where they are.
- Empty Trash first lists SweeperA's folders and their size, only works after typing exactly `yes`, and only empties SweeperA's folders (your own things in the Trash stay).
- Remove SweeperA and Tab completion change nothing while previewing.
- External drive cleaning removes `.DS_Store`/`._` clutter and keeps the real video files.
- The app menu starts in preview mode.
- Optimize preview, Touch ID status, History, Analyze, Status and the app list all run without errors.
- A safety guard refuses to touch anything outside the sandbox.
- The installer, on a fake Mac: copies the program, adds the PATH line only once (with a backup), and refuses to run on a non-Mac.
- `make-dmg.sh`, on a fake Mac with stand-in Mac tools: puts the app, an Applications shortcut and Read Me First.txt (with the version filled in) in the .dmg, turns `icon.png` into all 10 icon sizes, moves an older .dmg to the Trash, and stops cleanly, making nothing, when something fails or when it's not on a Mac.
- **The app's engine side (57 of the 132 checks):** every request the window sends (scan, apply, uninstall, leftovers of deleted apps, analyze, files by type, moving several files, status, undo, empty Trash, and so on) answers in the right form. Nothing moves without the window's confirm step. Preview mode blocks moves even then. Only the ticked groups move. An old or reused scan list is refused. Odd file names (quotes, tabs, accents) come through correctly.
- **The app window (`ui/app.html`), clicked through in a browser** against the real engine on a fake Mac: scan, preview, a real move and Undo; uninstalling an app (and an open app being skipped); an app "dropped" on the window (the cover that shows while dragging, an app from Downloads listed with its leftovers, preview, a real move and Undo, and an open app, a missing app and a non-app refused); Optimize's list; Analyze's disk map, going into folders and moving one; Old downloads; Status; emptying SweeperA's Trash folders; Light, Dark and Auto; the Drag apps here box and its + (the test window asks for a path instead of opening Finder); the Leftovers of deleted apps card, its list and preview; the Files tab (every type, the Unknown & previews row, sorting each way, search, choosing another folder, preview, a real move of two files and Undo, the warning for project files). It was also checked at the app's real window size and a smaller one.
- `make-app.sh`, `make-dmg.sh` and `install.sh` with stand-in Mac tools (33 checks): the app gets both Mac types (Apple Silicon and Intel), the engine and the page, a valid settings file and your icon; an older build goes to the Trash; without the Command Line Tools they explain how to get them; a build error stops everything and keeps the last good app.

**Not tested (needs a person on a real Mac):**
- **Dragging an app onto the real window or the Dock icon**, and **Open With > SweeperA**. The browser test can't do a real Mac drag, so the page was told "this app was dropped" by hand instead. GitHub's Mac checks that the drag-and-drop code compiles, not that it works.
- **The + button's Finder window, Choose Folder… on the Files tab, the real file previews (pictures from Quick Look), and the Light / Dark / Auto switch colouring the real window.** The browser test can't show these, so they were stood in for. GitHub's Mac checks that this code compiles, not that it works.
- **Nobody has opened the app yet.** GitHub's Mac compiled it, but nobody has run it. The window itself, the title bar colour, app icons in the Apps tab, the menus, and the "SweeperA is still working" question when you quit during a move have never been seen on a Mac. The Intel version was built but never run.
- Your own icon (`icon.png`) in the app and the .dmg, and the warning buyers see the first time they open it.
- Moving to the real macOS Trash (and any "control Finder" question macOS asks), Finder's "Put Back", and drives' own Trash folders.
- Anything that asks for the administrator password, Touch ID, Optimize's real repairs, Slim, and the live Status numbers.
- macOS permissions (Full Disk Access and the Downloads/Documents prompts).
- The real list of cache folders on your Mac: the folder locations come from Mole's research and Apple/app conventions, but a real Mac will show what is actually found.
- Apple Silicon-only parts and specific macOS versions.

---

## Remove SweeperA

In Terminal: `sweepera remove` (or, if you only have the app, `/Applications/SweeperA.app/Contents/Resources/sweepera remove`). Turn preview mode OFF first; with preview ON it only shows what it would remove. It moves the app, the program, its settings and logs to the Trash, and takes its 3 lines back out of `~/.zshrc`. Your earlier SweeperA Trash folders stay until you empty the Trash.

## What's in this folder

| File | What it is |
|---|---|
| `sweepera` | The engine: one script that does all the work and all the safety checks. The app and Terminal both use it. |
| `ui/app.html` | The app window (tabs, Scan button, tick lists, disk map). It goes inside the app. |
| `app/main.swift` | The small Mac program that shows the window and passes your clicks to the engine. |
| `make-app.sh` | Builds `build/SweeperA.app` on your Mac (needs Apple's free Command Line Tools). |
| `install.sh` | The installer, for your own Mac. |
| `make-dmg.sh` | Makes `dist/SweeperA-<version>.dmg` to sell (run it on your Mac). |
| `dmg-read-me.txt` | The "Read Me First" text that goes inside the .dmg. Edit it freely. |
| `icon.png` | The app icon (1024 x 1024, a blue sparkle in Apple's rounded-square shape). Replace it with your own if you like. |
| `build/`, `dist/` | Made by `make-app.sh` and `make-dmg.sh`: the finished app and .dmg. |
| `.github/workflows/build-dmg.yml` | Tells GitHub's Mac computers how to test SweeperA and make the .dmg (see "Or let GitHub make the .dmg"). |
| `.gitignore`, `.gitattributes` | Settings for GitHub: skip `build/` and `dist/`, and keep Mac-style line endings. |
| `tests/run-tests.sh` | The safe test kit (fake Mac in a temporary folder). |
| `tests/fake-mac.sh` | Builds that fake Mac (used by the test kit and the window test). |
| `tests/ui-dev-server.py` | Shows the app window in a normal web browser, connected to the engine running on a fake Mac (for trying the window on any computer: `python3 tests/ui-dev-server.py`, then open http://127.0.0.1:8765). Your real files are never used. |
| `FEATURES.md` | Every Mole command and option in plain English, and what SweeperA does with each. |
| `LICENSE` | SweeperA's license: the GNU GPL, version 3 (see "License" at the end). |
| `LICENSE-NOTES.md` | Mole's license, what it means for selling SweeperA, and the credit text. |
| `README.md` | This file. |

## Selling it

Short version: you can sell SweeperA on Gumroad. It contains no Mole code. Don't use the name "Mole" or its logo in the product name, title or ads. Before selling: check the name "SweeperA" isn't taken, and test on your Mac (above). SweeperA is open source under GPL-3.0 (see "License" at the end): you can sell the ready-made app, but buyers may share it, and anyone may build it from this code for free. Details and a ready credit text: LICENSE-NOTES.md.

## Make a .dmg to sell

A `.dmg` is the file Mac users expect to download: they open it and drag the app to Applications. It can only be made on a Mac, so `make-dmg.sh` does it there for you.

0. **Command Line Tools.** `make-dmg.sh` builds the app with `make-app.sh`, so it needs Apple's free Command Line Tools (see Install, step 3). If they are missing, it tells you.
1. **Your icon (optional).** SweeperA already has one: `icon.png` in the SweeperA folder. To use your own, save a square **1024 x 1024 PNG** over it. The script turns it into a Mac icon. If you delete it, the app gets macOS's plain standard app icon.
2. **The buyer's note (optional).** Open `dmg-read-me.txt` in TextEdit and add your Gumroad link or support email. It becomes **Read Me First.txt** inside the .dmg. Leave `{{VERSION}}` as it is: the script fills in the version number.
3. **Make it.** In Terminal, in the SweeperA folder, type `bash make-dmg.sh` and press Return.
4. You get `dist/SweeperA-1.0.0.dmg` inside the SweeperA folder. **That is the file you upload to Gumroad.**

Before you upload it, try it like a buyer: double-click the .dmg, drag SweeperA onto **Applications**, open it. Running the script again makes a fresh .dmg; the old one goes to the Trash.

**The "Apple could not verify SweeperA" warning.** Your buyers will see this the first time they open the app, because the app is not *notarized* (checked and stamped by Apple). It is safe to open, and **Read Me First.txt** tells them how: **System Settings > Privacy & Security > Open Anyway**. Say this on your Gumroad page too. To make the warning go away completely, you need Apple's Developer Program ($99 a year) to sign and notarize the app. `make-dmg.sh` doesn't do that yet; it can be added later. You won't see the warning on your own Mac, because you built the app there. To see what buyers see, download the .dmg from your Gumroad page once.

**A new version.** Change the number in the line `SS_VERSION="1.0.0"` near the top of the `sweepera` file, then run `bash make-dmg.sh` again. The .dmg name follows the number.

A buyer who installs from the .dmg gets the app. They can still use the Terminal commands by typing `/Applications/SweeperA.app/Contents/Resources/sweepera`.

### Or let GitHub make the .dmg (no Mac Terminal needed)

This folder is also a **public** GitHub repository (github.com/Adithyax2/SweeperA). Each time a change is uploaded to it, one of GitHub's Mac computers runs the safety tests and then `make-dmg.sh` (the file `.github/workflows/build-dmg.yml` tells it how).

- **To get the .dmg:** on github.com, open the repository, click **Actions**, then the newest green run. Scroll down to **Artifacts** and click **SweeperA-dmg**. You get a .zip with the .dmg inside.
- **To build again without changing anything:** go to **Actions**, click **Build the .dmg**, then **Run workflow**.
- **If a run stops with "The job was not acquired by Runner"**, GitHub had no Apple-chip Mac free. Click **Run workflow** again and pick **macos-15-intel** under "Which Mac to build on". The .dmg made there works on both Apple-chip and Intel Macs.
- **A red run** means a safety test or the build failed, so no .dmg was saved. Click the run to see why. (When a test fails, the run keeps a **test-sandbox** download instead. It holds only the fake test files and helps find the problem.)
- Because the repository is public, anyone signed in to GitHub can download these .dmg files too, and GitHub's standard Mac builds don't use up your free monthly minutes.
- The same "Apple could not verify SweeperA" warning applies: the GitHub build is not notarized either.

## Credits

SweeperA is an independent app. It is not made by, approved by, or connected to the Mole project. Thanks to Mole by tw93 (github.com/tw93/Mole, GPL-3.0), whose open-source code we studied to learn where macOS apps keep their caches. SweeperA contains no Mole code.

## License

Copyright (C) 2026 Adithya.G

SweeperA is free, open-source software under the **GNU General Public License, version 3** (GPL-3.0). You may use it, change it, share it and even sell it. Any copy you share, changed or not, must stay under GPL-3.0 and come with its source code. The full text is in the `LICENSE` file.

SweeperA comes with **no warranty**. Always keep a backup (Time Machine) before cleaning.
