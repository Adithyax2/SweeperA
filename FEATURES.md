# Mole's features, in plain English (and what SweeperA does with each)

Mole is a free, open-source Mac cleaner made by tw93 (github.com/tw93/Mole). This guide is based on version 1.75.0. You use it in the Terminal app by typing `mo` and a command, for example `mo clean`.

SweeperA is our own cleaner. We wrote it from scratch and copied no Mole code. It does the same jobs, but more carefully. You can use it in Terminal (`sweepera clean`) or as the SweeperA app.

**The big differences**

| | Mole | SweeperA |
|---|---|---|
| Where removed files go | `clean`, `purge` and `installer` delete files for good. | Everything goes to the Trash first, into one folder per run named "SweeperA" plus the date and time. Only `sweepera empty-trash` deletes for good. |
| Before anything is removed | `mo clean` starts removing at once. You only see a list first if you add `--dry-run`. | Every command shows a list first. You can untick items, then it asks you to confirm. In the menu and the app, preview mode is on at the start, so nothing moves until you turn it off. |
| Changing your mind | No undo. | `sweepera undo` puts a whole run back where it was. |

---

## Words used in this guide

- **Terminal**: the Mac app where you type commands.
- **Command**: a word you type after `mo` or `sweepera`, like `clean`.
- **Option**: an extra word that changes a command, like `--dry-run`. Options start with one or two dashes.
- **~**: your home folder (the one with your name). `~/Library/Caches` means the Caches folder inside the hidden Library folder in your home folder.
- **Cache**: files an app saves so it loads faster. The app makes them again when needed.
- **Log**: a diary file where an app writes what it did. Only useful when fixing problems.
- **Leftovers**: files an app leaves behind after you delete the app.
- **Delete for good**: gone at once, not in the Trash, can't be undone.
- **Move to the Trash**: the file is still in the Trash, and still uses space, until the Trash is emptied. You can put it back.
- **Admin password**: the Mac password you type to change system files. In Terminal this is called "sudo".
- **Preview** (also "dry run"): shows what would happen and changes nothing.
- **Ticked / unticked**: whether an item in a list is selected. Ticked items are removed when you confirm.
- **Developer tools**: tools for people who write software. On a design or video Mac most of those rows find nothing.

---

## Summary: every Mole command at a glance

| Mole command | What it does | What Mole deletes or changes | SweeperA |
|---|---|---|---|
| `mo` | Opens a menu with the 5 main jobs | Nothing by itself | **Changed**: `sweepera` opens a bigger menu plus a "More..." menu. Preview mode is on at the start. |
| `mo clean` | Frees space: caches, logs, leftovers (499 kinds of items) | Deletes for good, and empties your Trash. System files need the password. | **Changed**: `sweepera clean`. To the Trash, list first. 37 of the 499 rows are left out or only shown as a tip. |
| `mo uninstall` | Removes apps and their leftovers | Moves to the Trash (for good with `--permanent`). Also quits the app and tidies the Dock, login items and Homebrew. Never removes system-wide files. | **Changed**: `sweepera uninstall`. Always the Trash. You quit the app yourself. No Dock, login item or Homebrew steps. It also offers system-wide files, unticked when they need the password. |
| `mo optimize` | Runs 19 maintenance tasks | Deletes some files for good, changes settings, compacts databases. Some tasks need the password. | **Changed**: `sweepera optimize`. You tick the tasks. Files go to the Trash; databases get a backup copy first. |
| `mo analyze` | Shows what fills your disk | Moves items you pick to the Trash | **Changed**: `sweepera analyze`. Simpler lists, also to the Trash. |
| `mo status` | Live health screen | Nothing | **Changed**: `sweepera status`. Simpler: no network, no alerts. |
| `mo purge` | Removes build folders in coding projects | Deletes for good | **Changed**: `sweepera purge`. To the Trash, stricter checks, skips cloud folders. |
| `mo installer` | Removes installer files (.dmg, .pkg, .zip...) | Deletes for good | **Changed**: `sweepera installer`. To the Trash. Most files start ticked (Mole ticks none). |
| `mo slim` | Makes apps smaller on Apple Silicon Macs | Rebuilds the app; the original goes to the Trash | **Changed**: `sweepera slim`, marked experimental, works differently inside. |
| `mo touchid` | Lets you use Touch ID instead of typing the password in Terminal | Edits one system file | **Same**: `sweepera touchid`. macOS 14 or newer only. |
| `mo completion` | Makes the Tab key finish command names | Adds lines to your Terminal settings file | **Changed**: `sweepera completion`. zsh and bash only. |
| `mo update` | Updates Mole | Replaces Mole's files | **Changed**: `sweepera update` only tells you how to update. |
| `mo remove` | Removes Mole from the Mac | Deletes most Mole files for good | **Changed**: `sweepera remove`. Everything to the Trash. |
| `mo history` | Lists what Mole did | Nothing | **Changed**: `sweepera history`, no options. |
| `mo --help`, `mo --version` | Help text, version info | Nothing | **Same**: `sweepera help`, `sweepera --version`. |
| Whitelist files | Lists of things Mole must skip | Nothing | **Changed**: one "never touch" list, `sweepera protect`. |
| (no Mole command) | Undo | - | **Added**: `sweepera undo`. |
| (inside `mo clean`) | Empty the Trash | Deletes the Trash for good | **Changed**: its own command, `sweepera empty-trash`. |

---

## 1. The menu: `mo`

**What it does.** Typing just `mo` shows a menu: Clean, Uninstall, Optimize, Analyze, Status.

**Options (keys).**
- Arrow keys (or j and k): move up and down.
- Enter, or the keys 1 to 5: start that item.
- M: print the help text and close.
- V: print version info and close.
- T: turn Touch ID for the password on or off (the hint shows only while it is off).
- U: update Mole (shown only when an update is waiting).
- Q: quit.
- `--debug` (works with every command): writes extra detail to a log, for fixing problems.

**What it deletes / changes.** Nothing by itself. Once you pick an item, the menu closes and that command runs. The menu also checks online for a new Mole version in the background (once a day).

**In SweeperA: changed.** Type `sweepera` (Terminal menu), or open the SweeperA app (one window with tabs).
- The app window's sections (in the sidebar): Clean (with Installer files and Build folders), Apps (uninstall, with a Drag apps here box and a Leftovers of deleted apps card), Optimize, Analyze (with Old downloads and Big files), Files (every file sorted by type), Status, Undo (with Empty SweeperA's Trash folders). A Light / Dark / Auto switch and the Preview mode switch sit at the bottom of the sidebar. The window has the same jobs as the Terminal menu, but History, external drives, the Protected list and the other More... items are only in Terminal for now.
- Terminal menu: Clean, Uninstall, Optimize, Analyze, Status, Purge, Installers, Undo, Empty Trash, Turn preview mode on/off, More...
- More... menu: History, Undo, Clean an external drive, Protected list, Project folders for Purge, Touch ID, Slim (experimental), Tab completion, Update, Remove SweeperA, Help.
- Preview mode is ON the first time. While it is on, commands only show what they would do. Turning it off asks you to confirm. It stays off until you turn it on again.
- After a command you come back to the menu (Mole closes).
- No online update check and no key shortcuts.
- Options that work with any command: `-n` or `--dry-run` (preview) and `--debug`. Also `-h` or `--help` (help) and `--version`.
- When you type a command yourself in Terminal (not from the menu), preview is off unless you add `-n`. You still see the list and confirm.
- It won't run with `sudo` in front. It asks for the password itself, once, when needed.

---

## 2. Free up space: `mo clean`

**What it does.** Looks in 499 known places for caches, logs, temporary files and leftovers, and removes them.

**Options.**
- `--dry-run` or `-n`: only show what would be removed. The list is saved in `~/.config/mole/clean-list.txt`.
- `--whitelist`: edit the list of things clean must skip. It suggests about 60 common ones.
- `--external /Volumes/DriveName`: clean hidden Mac files on an external drive instead (see the end of this section).
- `--debug`: extra detail for fixing problems.
- `--help`: show help.

**What it deletes / changes.**
- Everything is deleted for good, at once. There is no list to untick.
- It also empties your whole Trash.
- The System part runs only if you type the admin password when asked.
- Many rows wait until the app is closed. Not all do.
- Skipped unless you change the whitelist: test-browser downloads (Playwright, Cypress), Gradle caches, Ollama AI models, JetBrains, the Finder cache, iCloud Drive files, and Finder's .DS_Store and "._" files.

**How `sweepera clean` works.**
- It scans, then shows groups with sizes. You tick or untick, then confirm.
- The full list of every file is saved in `~/Library/Logs/SweeperA/last-preview.txt`.
- Everything goes to the Trash, into one "SweeperA (date and time)" folder. `sweepera undo` puts it back.
- Rows that need the admin password start unticked. If you tick some, the password is asked once at the end.
- Files of apps that are open are skipped.
- Your protected list is never touched.
- Never touched either: your Keychains (saved passwords), Mail's mailboxes, Messages history and attachments, the Photos folder, iPhone backups, your SSH and GPG keys, system folders, and the main folders themselves (Desktop, Documents, Downloads, Movies, Music, Pictures...).
- It never reaches inside an app, or inside a Photos, Final Cut Pro, iMovie, Music, TV, Logic, GarageBand or Lightroom library, or a Premiere, After Effects or DaVinci Resolve project file.
- The two wide sweeps ("App caches (all other apps)" and "App logs") skip Apple, Microsoft, Google, Homebrew, JetBrains, password managers, VPN and proxy tools, typing tools, AI apps and models, and a few others.
- Options: `-n` (preview), `--whitelist` (opens your protected list), `--external /Volumes/DriveName`, `--debug`, `-h`. `--yes` (skip the question) is not offered.

Below, Mole's sections in Mole's order. The codes (like SYS-11) are Mole's row numbers; the appendix maps every one.

### 2.1 System (needs the admin password)

Mole cleans:
- Old cache, temp and log files in the main Library folder (7+ days old).
- System crash reports and system logs (7+ days), plus Adobe and Creative Cloud system logs.
- Old "Install macOS" apps in Applications (14+ days old, only when no update is waiting, the installer is for another macOS version and it isn't running).
- Copies that Chrome, Brave, Edge and similar browsers make of themselves for safety checks.
- The system icon cache and graphics (GPU) caches.
- Unfinished wallpaper downloads (1+ hour old).
- System diagnostic logs, power logs and memory reports in a protected macOS folder.

In SweeperA:
- Same rows, to the Trash. Rows that need the password start unticked.
- Old macOS installers: SweeperA only checks that the app is 14+ days old. It does not check the version or waiting updates. Read the name before you tick it.
- GPU caches wait 1 day (same as Mole). Wallpaper downloads wait 1 day (Mole: 1 hour).

Left out in SweeperA:
- SYS-11 to SYS-14 (diagnostic, power and memory logs in /private/var/db): that folder holds macOS's own databases. Too risky.

### 2.2 User essentials

Mole cleans:
- Every app's cache folder in `~/Library/Caches` (a few are skipped).
- Every app's logs in `~/Library/Logs`.
- Your whole Trash, emptied for good.
- The "Recent items" lists (in the Apple menu and Finder).
- Copies of Mail attachments older than 30 days, only when Mail is closed and they add up to 5 MB or more. These are copies Mail makes when you open an attachment; the original stays in the email.
- Finder's .DS_Store files in your home folder (small files that remember folder view settings). Off by default.

In SweeperA:
- Same, as "App caches (all other apps)" and "App logs". Folders that have their own, more careful row are left to that row.
- Recent items lists start unticked (Mole clears them).
- .DS_Store files start unticked; at most 500, at most 5 folders deep.

Left out in SweeperA:
- USR-03 (emptying the Trash): SweeperA puts things in the Trash, so emptying it is a separate step, `sweepera empty-trash`.

### 2.3 App caches (mostly Apple's own)

Mole cleans:
- Saved window positions ("reopen windows when logging back in" data).
- Thumbnail and icon caches (Quick Look, icon services).
- Caches of Photos analysis, Siri, Apple ID, Contacts photos, Messages stickers and previews, Maps tiles, Music artwork, App Store, Stocks, Help, Memoji, Apple Intelligence and similar Apple helpers.
- Diagnostic reports and crash reporter data.
- Caches inside every App Store app's own folder (Containers), and logs and caches in shared app folders (Group Containers).
- Unfinished downloads in Downloads: .download (Safari), .crdownload (Chrome), .part (others), when not in use.
- The Handoff clipboard (copy on one device, paste on another), after 1 hour.

In SweeperA:
- Same rows.
- Unfinished downloads only if older than 1 day, so a download that is still running is left alone.
- Wallpaper cache starts unticked and must be 7+ days old.
- Handoff clipboard waits 1 day.

Left out in SweeperA: nothing.

### 2.4 Browsers

Mole cleans:
- Caches of Safari, Chrome, Edge, Arc, Dia, Brave, Firefox, Opera, Vivaldi, Zen, Orion, Comet, Helium, Yandex, QQ Browser, BrowserOS, Chromium and others. Not your history, bookmarks, passwords or logins.
- "Service Worker" storage: offline copies that websites save. Mole keeps it for web apps people use offline: Google Docs, Sheets, Slides, Drive and Gmail, Figma, Notion, Photopea, Pixlr, CapCut, GitHub, Excalidraw and a few more.
- Old browser versions left inside the Chrome, Edge and Brave apps.
- Old copies kept by the Edge updater.
- Mole waits for some browsers to close (Chrome, for example), but not all (Safari's cache is cleaned even while Safari is open).

In SweeperA:
- Every browser row is skipped while that browser is open.
- Chrome's Service Worker storage (row "Chrome website offline data (Service Workers)") starts **unticked**, because SweeperA can't keep Mole's list of kept websites (Google Docs, Figma, Notion, Photopea and others). If you tick it, those web apps download their offline files again, and offline work they haven't synced yet could be lost.
- SweeperA has no Service Worker rows for Arc, Brave, Vivaldi or Dia.
- Edge updater copies (row "Old Edge updater files"): the newest one is kept.

Left out in SweeperA:
- BRW-40 to BRW-42 (old versions inside the Chrome, Edge and Brave apps): changing files inside an app can break it, and the browser removes these itself after it updates.

### 2.5 Cloud & Office

Mole cleans:
- Caches of Dropbox, Google Drive, OneDrive, Box, Baidu Netdisk and Alibaba Cloud. Only caches, never your synced files.
- Caches, temp files and logs of Word, Excel, PowerPoint and Outlook; caches of Pages, Numbers and Keynote, WPS Office, Thunderbird and Apple Mail (the cache, not your mail).

In SweeperA: the same, each skipped while its app is open.

Left out in SweeperA: nothing.

### 2.6 Developer tools

Mole cleans:
- Download caches of coding tools: npm, pnpm, Yarn, Bun, pip, Poetry, uv, Conda, Go, Rust (Cargo), Ruby gems, PHP Composer, NuGet and more.
- Build caches: TypeScript, Vite, Webpack, Turbo, ESLint, Bazel, Zig and others.
- Apple's Xcode: DerivedData (build files), old device-support files (keeps the 2 newest), simulator caches and logs, test data.
- Android Studio, Gradle, Expo, Flutter caches.
- Editors: VS Code, Cursor, Zed, Sublime Text caches.
- AI coding tools: old versions of Claude Code, Cursor Agent, GitHub Copilot CLI and Codex (keeps the newest), plus their caches and logs.
- Database and API apps (TablePlus, DBeaver, Postman, Insomnia...), CI tools, Docker BuildX, Kubernetes, Homebrew's download cache.
- For some tools Mole runs the tool's own clean command (for example `npm cache clean`, `pip3 cache purge`, `brew cleanup`, `docker builder prune`). Those delete for good.

In SweeperA:
- SweeperA never runs another tool's clean command.
- Where that cache is a plain folder, SweeperA moves the folder to the Trash instead: npm (`~/.npm/_cacache`), Corepack, Bun, uv, mise, Cargo and rustup.
- For the rest it prints a tip with the command to run yourself, only in Terminal and only when the tool is installed: `brew cleanup --prune=30`, `docker builder prune`, `go clean -modcache`, `conda clean --index-cache --tarballs --logfiles`, `pnpm store prune`, `nix-store --gc`, `tart prune --older-than 30`, `xcrun simctl delete unavailable`, `gh config clear-cache`. The app shows no tips.
- pip, micromamba and Go's build cache get no tip. pip's and Go's cache folders sit in `~/Library/Caches`, so "App caches (all other apps)" offers them anyway.
- Gradle caches start unticked (Mole skips them by default).
- Xcode's two system caches need the password and start unticked.
- Leftover test-browser profiles: after 1 day and only when not in use (Mole: 2 hours).

Left out in SweeperA:
- DEV-55 to DEV-58 (caches inside your coding projects: Next.js, Python, Flutter): `sweepera purge` handles project folders.
- DEV-83 (old JetBrains IDE versions): JetBrains is protected. Mole protects it by default too.
- DEV-90 (stopping leftover test browsers that are still running): SweeperA never stops programs.
- DEV-140, DEV-142, DEV-144 (old Codex runtimes, old Codex background-service versions, Codex marketplace leftovers): Mole uses Codex-specific checks to know which version is still in use. SweeperA doesn't guess.
- DEV-153 (data inside iPhone simulators that are shut down): needs a check of each simulator's state.
- DEV-164 (VS Code, Insiders and Cursor extensions the editor marked as old): needs the editor's own list.
- Tip only: DEV-05, 22, 24, 34, 36, 41, 62, 170 (and VIR-09 in Virtualization).
- Not run and no tip: DEV-01 (npm; the same folder is offered as "Npm cache"), DEV-12 (pip), DEV-23 (micromamba), DEV-25 (Go build cache).

### 2.7 Apps & utilities

Mole cleans caches (and some logs) of:
- Chat and meetings: Slack, Discord, Zoom, Teams, WhatsApp, Telegram, Skype, WeChat, QQ, WeCom, DingTalk, Feishu/Lark, Tencent Meeting.
- AI apps: ChatGPT, Claude, LM Studio.
- Design and video: Adobe apps, the Adobe Media Cache, Figma, Sketch, Final Cut Pro, DaVinci Resolve (including the CacheClip folder in Movies), Premiere Pro, ScreenFlow, Blender, Cinema 4D, Autodesk, SketchUp, JianyingPro.
- Music and video players: Apple Music, Podcasts, TV, Plex, VLC, IINA, mpv, and several Chinese music and video apps.
- Download and torrent apps: Downie, Folx, aria2, Transmission, qBittorrent; NeatDM's unfinished downloads after 30 days.
- Games: Steam, Epic, Battle.net, EA, GOG, Riot, Minecraft, Lunar Client, the PCSX2 and RPCS3 emulators.
- Notes and productivity: Notion, Obsidian, Logseq, Bear, Evernote, Spark, Airmail, Todoist, Alfred, CleanShot, MindNode and more.
- Terminal tools: Warp, Ghostty, the Zsh completion cache, less history, a Vim temp file.
- Remote desktop: TeamViewer, AnyDesk, ToDesk, Sunlogin.
- Unfinished update downloads of a few apps (after 3 days).
- Old Autodesk Fusion versions.

For video work, what these caches are:
- Adobe Media Cache: audio and preview files Premiere, After Effects and Media Encoder make from your footage. They rebuild them, so the next time you open a project it may take a while.
- DaVinci Resolve CacheClip: Resolve's render cache. Resolve renders again when needed.
- Final Cut Pro cache: the app's own cache, not your library. Final Cut libraries are never touched.

In SweeperA:
- Skipped while the app is open: all Adobe caches (while any Adobe app runs), the Adobe Media Cache (while Premiere, After Effects, Media Encoder, Audition, Prelude or Character Animator runs), Final Cut Pro, DaVinci Resolve (both rows), ScreenFlow and the Premiere Pro cache. Mole checks the Adobe caches too, but not Final Cut Pro, DaVinci Resolve, ScreenFlow or the Premiere Pro cache.
- The Media Cache row is named "Adobe Media Cache (Premiere/After Effects rebuild it)".

Left out in SweeperA:
- GUI-53 (old Autodesk Fusion versions): Mole checks which Fusion version is in use first. SweeperA doesn't guess.

### 2.8 Virtualization

Mole cleans caches and temp files of VMware Fusion, Parallels, UTM, VirtualBox, Lima and Vagrant. Never the virtual machines themselves. It also runs Tart's own clean command.

In SweeperA: same. Tart is a tip only (VIR-09).

### 2.9 Application Support

Mole cleans web caches (folders named Code Cache, GPUCache and similar) inside every app's Application Support folder. Apps built on web technology, like Slack or VS Code, keep them there. Also some App Store download logs.

In SweeperA: same, as "App web caches (Code Cache, GPUCache...)".

### 2.10 App leftovers (files of apps you deleted)

Mole cleans:
- Caches, logs and saved window states of apps that are no longer on the Mac, if unchanged for 30 days.
- Claude Desktop's workspace virtual machines when Claude Desktop is gone (7+ days old).
- Background services in `/Library/LaunchAgents` and `/Library/LaunchDaemons` whose app is gone (password).
- Admin helper programs in `/Library/PrivilegedHelperTools` whose app is gone (password, signature check).
- Empty folders that CleanMyMac leaves behind.

In SweeperA:
- "Leftovers of deleted apps": caches, logs and saved window states, 30+ days unchanged, up to 100 of each kind. All start unticked. SweeperA asks Spotlight first whether the app still exists somewhere. If it can't read every installed app, it guesses nothing.
- Claude's virtual machines: same rule (7+ days, Claude Desktop gone).
- "Background services of deleted apps": password, unticked. Services of security, VPN and company-management tools, Homebrew and a few others are never offered.
- **New in the app: a card on the Apps tab.** It looks for these leftovers by itself and asks "Do you want to delete them too?". On that card it also looks at settings files, app data folders and web data named after the app (like `com.maker.app`), and lists them one row per app maker. Same rules: unticked, 30+ days unchanged, never files of an app you still have.

Left out in SweeperA:
- ORP-07 (admin helper programs): they run with full system rights. Too risky to judge by name.
- ORP-08 (empty CleanMyMac folders): tiny, and they belong to another cleaner.

### 2.11 Apple Silicon updates

Mole cleans the Rosetta 2 caches (Rosetta runs older Intel apps) and a media service cache. Apple Silicon Macs only.

In SweeperA: same. The system Rosetta cache needs the password and starts unticked.

### 2.12 Device backups & firmware

Mole cleans old iPhone, iPad, iPod and Apple TV software update files (.ipsw). Never your iPhone backups.

In SweeperA: same, ticked. iPhone backups are on the never-touch list.

### 2.13 Time Machine

Mole deletes unfinished Time Machine backups that are 48+ hours old, using Apple's own tool.

Left out in SweeperA:
- TM-01 and TM-02: Time Machine backups can't go to the Trash. Deleting them is permanent, so SweeperA leaves them alone.

### 2.14 Large files, project folders and other notes (report only)

Mole also prints notes and changes nothing: Time Machine snapshots on this Mac, other apps' disk snapshots, a very large power log, login items whose app is gone, project build folders, unused Homebrew packages, extra Rust and Android tool versions, old simulator systems, OrbStack data, and large files (1 GB or more).

In SweeperA: no notes are printed. Use `sweepera analyze` ("Big files") for large files, `sweepera purge` for project folders, and `sweepera optimize` for login items and broken background helpers.

### 2.15 Special finders

- **Orphan leftovers**: see 2.10.
- **.DS_Store files**: see 2.2. `sweepera optimize` can also stop Finder making them on network and USB drives.
- **External drives** (`mo clean --external /Volumes/DriveName`): Mole cleans the drive's temporary items folder, and (only if you change the whitelist) the "._" side files and .DS_Store files that Macs leave on other drives. Deleted for good. Internal and network drives are refused. The drive's own Trash is never touched.
- **In SweeperA**: `sweepera clean --external /Volumes/DriveName`, or More... > "Clean an external drive". Same three kinds. The temporary items folder starts ticked; "._" files and .DS_Store files start unticked (up to 4000 files). Everything goes to that drive's own Trash. Internal and network drives are refused.

---

## 3. Remove apps: `mo uninstall`

**What it does.** Removes apps and the files they leave behind.

**Options.**
- App names (for example `mo uninstall Zoom`): pick apps by name. Without names you get a list to choose from.
- `--dry-run` or `-n`: show what would be removed.
- `--permanent`: delete for good instead of using the Trash.
- `--with-data`: also select the app's personal data.
- `--keep-data`: select no personal data.
- `--list`: print the list of apps and stop.
- `--whitelist`: gives an error (only clean and optimize have whitelists).
- `--debug`, `-h`.

**What it deletes / changes.**
- The app, to the Trash by default.
- Leftovers in your Library: caches, logs, settings, saved window state, app data containers, app scripts, cookies, web data, background helpers.
- Plug-ins, including audio plug-ins (AU, VST).
- Crash reports.
- Personal data: by default only the app's own; shared group folders and browser or game data are held back. Press D in the preview to choose.
- Homebrew apps: removed with Homebrew, which may later remove unused packages too.
- Steam games: only the launcher.
- System-wide files in `/Library`: shown for review only, never removed.
- Also: quits the app (forcing it if needed), stops its background helpers, removes it from login items and the Dock, unregisters it from macOS, warns about system extensions, and lists mentions of it in Terminal and AI-tool settings files (without changing them).
- Protected: Apple's system apps. But Xcode, Final Cut Pro, Motion, Compressor, Logic, GarageBand, iMovie, Pages, Numbers and Keynote can be removed. 17 security products are refused; use their own uninstaller.

**In SweeperA: changed.** `sweepera uninstall`
- Lists apps in Applications (and one folder deeper) and in `~/Applications`, with sizes. Not offered: Safari, Finder, System Settings, App Store, apps in /System or Utilities, and SweeperA itself. Apple apps you installed yourself (iMovie, GarageBand, Pages, Final Cut Pro...) are offered, like in Mole.
- Names: exact match first, then part of the name. Upper or lower case doesn't matter.
- If an app is open, SweeperA asks you to quit it first. It never force-quits.
- What it finds, and what starts ticked:
  - The app itself: ticked.
  - Settings, caches and logs named after the app (including cookies, web data, saved window state, background helpers, app scripts): ticked.
  - The app's data folders (Containers, Application Support): ticked; unticked with `--keep-data`.
  - Shared group data (Group Containers): unticked.
  - System-wide files in `/Library` (caches, settings, background services, admin helpers, support files): **unticked** when they need the password (tick them if you want them gone); ticked if you own them. Mole never removes these.
  - Found by the app's name (names of 4+ letters): caches and logs ticked; the Application Support folder unticked (ticked with `--with-data`); crash reports ticked.
- Everything goes to the Trash. `--permanent` is refused with a warning.
- Not done: Homebrew (it prints a tip to run `brew uninstall --cask` yourself), force-quitting, Dock, login items, stopping background helpers, plug-ins, the list of refused security products.
- Tip: background helpers you moved to the Trash may keep running until you restart the Mac.
- **New in SweeperA (not in Mole): drag an app onto the window or the Dock icon** (or Open With > SweeperA). The Apps tab shows just that app with the files above and asks first. Apps outside the list work too when they sit in your home folder (for example in Downloads). Refused: Apple's apps and SweeperA itself, apps inside another app or inside `~/Library`, apps already in the Trash, apps outside Applications and your home folder (other drives, disk images), and open apps.
- **New in SweeperA: the + button and the Drag apps here box** below the app list. Drop an app on the box, or press + to pick apps in Finder's Open window. Same checks as dragging.

---

## 4. Maintenance: `mo optimize`

**What it does.** Runs up to 19 small maintenance tasks, then checks the Mac's health.

**Options.**
- `--dry-run`: show what would be done.
- `--whitelist`: choose tasks to always skip (saved in `~/.config/mole/whitelist_optimize`).
- `--debug`.

**What it deletes / changes.** Mole runs every task that applies, without a list to untick. Files it removes are deleted for good. Some tasks need the password.

| Mole task | What it does | In SweeperA |
|---|---|---|
| Finder cache refresh | Rebuilds Finder previews and icons | Same. Ticked. Old caches go to the Trash. |
| Old saved states | Removes "reopen windows" data older than 30 days | Same. Ticked. To the Trash. |
| Broken settings files | Removes damaged settings files | Same. Ticked. To the Trash. |
| DNS flush (password) | Clears the list of website addresses (fixes some "site not found" problems). Skipped when a VPN is on. | Ticked, password. No VPN check. |
| Compact databases | Shrinks Mail, Messages and Safari databases (when those apps are closed) | Unticked. Safari history, Safari tabs and Mail's index only; no Messages. Backup copy in the Trash first. |
| Stop .DS_Store on network/USB drives | A Finder setting | Same. Ticked. |
| Remove old risky settings | Turns off old tweaks (App Nap off, disk image checks off) | Same. Ticked. |
| Network reset (password) | Resets network routes when the network looks stuck | Ticked, password; only offered when the Mac has no network route. |
| Permission repair (password) | Repairs your home folder permissions | Ticked, password; only offered when needed. |
| Spotlight rebuild (password) | Rebuilds search, only when search is slow and the Mac is plugged in | Unticked, password. Offered whenever Spotlight is on. |
| Spotlight orphan rules | Removes search rules for apps that are gone | Left out. |
| macOS maintenance scripts (password) | Runs macOS's daily, weekly and monthly scripts | Ticked, password; only if they haven't run for 7 days. |
| Recent-items lists | Repairs damaged recent-items lists | Same. Ticked. To the Trash. |
| Disk check | Checks the disk for errors (off unless turned on by a setting) | Unticked. Read-only. |
| Login items | Lists apps that start at login (report only) | Unticked. Shows the list. |
| Download history list | Clears macOS's list of files you downloaded | Ticked. Backup copy in the Trash first. |
| Broken background helpers | Lists helpers whose program is gone (report only) | Unticked. Moves them to the Trash. |
| Notifications database | Removes notifications older than 30 days (if the file is 50 MB+) | Ticked. Backup copy first. |
| App-usage database | Removes usage records older than 90 days (if 100 MB+) | Ticked. Backup copy first. |

Mole also checks memory, CPU, idle virtual machines and runaway programs, and may offer to eject mounted disk images (not system ones) when macOS's security check is busy.

**In SweeperA: changed.** `sweepera optimize`
- You see a list of tasks that apply to your Mac, untick what you don't want, then confirm.
- Removed files go to the Trash. Databases get a backup copy in the Trash before they change.
- Undo puts back moved files, but not setting changes or database changes. The backup copies stay in the Trash folder if you need them.
- Password tasks are batched into one password prompt. Several of them start ticked (DNS, network, maintenance scripts, permissions).
- Extra task "Eject mounted disk images": unticked. It tries to eject every mounted disk image (.dmg or sparse bundle). If you keep project files on a disk image, leave it unticked.
- No health checks, no Spotlight orphan rules.
- `--whitelist` opens your protected list (files, not tasks). To skip a task, untick it.
- Options: `-n`, `--debug`, `-h`.

---

## 5. See what fills your disk: `mo analyze`

**What it does.** A disk explorer. It shows your Home, Library, Applications, other drives, iPhone backups, old downloads (90+ days), Xcode and Docker data, and lets you browse folders by size. It also lists the 20 biggest files (1 MB or more).

**Options.**
- A folder name (for example `mo analyze ~/Movies`): start there.
- `--json`: print the result as data for other programs.
- `-h`.

**What it deletes / changes.** Only what you choose, one item at a time, and only to the Trash. Important system and personal folders are refused.

**In SweeperA: changed.** `sweepera analyze` (or `sweepera analyze ~/Movies`)
- Menu: your home folder, Applications, old downloads (90+ days), big files (1 GB or more in your home folder), external drives, somewhere else.
- Old downloads and big files: a list where nothing starts ticked. Big files skips the Trash, iCloud Drive, Photos and Final Cut libraries, and apps.
- Browsing shows the 40 biggest items in a folder: look inside, show in Finder, or move to the Trash (one item, with a confirm).
- If the item is a whole library (Photos, Final Cut Pro, Music...), it warns you first. Moving a library moves everything in it.
- Your never-touch list and protected list still apply. Items inside Documents, Movies and other main folders can be moved; the main folders themselves can't.
- No `--json`.
- **New in the app: the Files tab.** Every file in your home folder (or a folder you choose), sorted by type: video, audio, images, projects (Premiere Pro, After Effects, DaVinci Resolve, Photoshop, Illustrator and 50 more kinds), documents, archives, and unknown & previews (render previews, peak files, conformed audio, proxies, media cache, auto-saves, backups, temporary files, unfinished downloads, unknown types). Shows size, created and modified dates, and a picture of each file. Sort by size, modified, created or type, either way round. Tick files to move them to the Trash together (one Undo for all). It only looks until you press the button and confirm. Hidden files, `~/Library`, the Trash, apps and coding folders are left out; each type lists its 300 biggest files.

---

## 6. Live health view: `mo status`

**What it does.** A live screen with CPU, memory, disk, power and battery, network, the busiest programs, a health score and a one-line diagnosis.

**Options.**
- `--json`: print one snapshot as data and stop.
- `--watch`: keep printing snapshots as data.
- `--interval`: how often `--watch` prints.
- `--proc-cpu-threshold`, `--proc-cpu-window`, `--proc-cpu-alerts`: when to warn about a program using too much CPU, or turn that off.
- `-h`.

**What it deletes / changes.** Nothing. It only saves two display choices in `~/.config/mole/status_prefs`.

**In SweeperA: changed.** `sweepera status`
- Shows a health score (Good, OK or Needs attention), Mac model, uptime, CPU, memory, disk, battery and charge cycles, and the 5 busiest apps. Updates every 2 seconds; press q to quit.
- `--once`: print it once and stop.
- In the app: the Status tab updates every few seconds.
- No network, no diagnosis line, no CPU alerts, no data output.
- Changes nothing.

---

## 7. Coding project folders: `mo purge`

**What it does.** Finds build folders inside coding projects (like node_modules, target, build, dist, .venv, Pods, DerivedData) and removes the ones you pick. Coding tools can make them again.

**Options.**
- `--paths`: edit the list of folders to search.
- `--dry-run` or `-n`: show only.
- `--yes`: allow it to run without a person at the keyboard.
- `--include-empty`: also list empty build folders.
- `--debug`, `-h`.

**What it deletes / changes.**
- Searches ~/www, ~/dev, ~/Projects, ~/GitHub, ~/Code, ~/Workspace, ~/Repos, ~/Development, ~/Developer, cloud folders (`~/Library/CloudStorage`) and three AI-tool work folders. On the first run it also looks for other project folders.
- Looks for 34 kinds of build folders.
- Protected: folders saved in git, folders with key files, folders in use, running projects.
- Folders changed in the last 7 days start unticked. Cloud folders get a warning.
- Deletes for good.

**In SweeperA: changed.** `sweepera purge`
- Same folders, minus cloud folders: Dropbox, Google Drive, OneDrive and iCloud Drive folders are skipped completely. No automatic search for other project folders; add them with `--paths` or More... > "Project folders for Purge".
- A build folder counts only if the project file that makes it sits next to it (for example node_modules needs package.json and a lock file).
- Skipped: folders with their own git, folders holding keys or certificates, projects in use right now, folders saved in git.
- Folders used in the last 7 days start unticked. Empty folders are not listed.
- Everything goes to the Trash.
- `--paths` menu: add a folder, remove a folder, go back to the usual places.
- Options: `-n`, `--debug`, `--paths`, `-h`. `--yes` is not offered.

---

## 8. Installer files: `mo installer`

**What it does.** Finds installer files you no longer need: .dmg, .pkg, .mpkg, .iso, .xip, and .zip files that hold an app or installer.

**Options.** `-n` (preview), `--debug`, `-h`.

**What it deletes / changes.**
- Looks in Downloads, Desktop, Documents, Public, `~/Library/Downloads`, the Shared folder, Homebrew's cache, iCloud Drive's Downloads, Mail's downloads and Telegram, two folders deep.
- Nothing starts ticked. You pick.
- Deletes for good.

**In SweeperA: changed.** `sweepera installer`
- Same file types and places, two folders deep.
- Goes to the Trash.
- .dmg, .pkg, .mpkg and .xip files start **ticked**; .iso and .zip files, anything in Documents, and anything from the last day start unticked. Mole ticks nothing.
- Check the list: a .dmg is not always an installer. Some people keep archives or encrypted disk images as .dmg files.
- Files from iCloud Drive's Downloads folder go to the Trash on all your devices.

---

## 9. Smaller apps: `mo slim`

**What it does.** On Apple Silicon Macs, many apps also carry code for older Intel Macs. Slim removes that Intel part to save space.

**Options.** `-n` (preview), `--debug`, `-h`.

**What it deletes / changes.**
- Makes a slim copy, checks it is still correctly signed and accepted by macOS's security check, then puts the original app in the Trash and the copy in its place.
- Skips App Store apps, Apple apps, apps that are open, and apps not owned by you.

**In SweeperA: changed (experimental).** `sweepera slim`
- Same idea and the same kinds of skips (Apple, App Store, open apps, apps owned by someone else). Only apps signed by a known developer.
- Uses Apple's own copy tool to make the slim copy, checks the signature and macOS's security check, then moves the original to the Trash.
- The list shows no sizes.
- Undo can't put a slimmed app back, because the slim copy now sits in its place. To go back, move the slim app to the Trash and drag the original out of the "SweeperA (date)" folder in the Trash into Applications.

---

## 10. Touch ID for the password: `mo touchid`

**What it does.** Lets you use your fingerprint instead of typing the admin password in Terminal.

**Options.** `enable`, `disable`, `status`, nothing (asks you), `-n` (preview), `-h`.

**What it deletes / changes.** Adds or removes one line in a system file, `/etc/pam.d/sudo_local`. On older macOS it edits `/etc/pam.d/sudo` and keeps one backup. Needs the password.

**In SweeperA: same.** `sweepera touchid` with the same words. Only on macOS 14 or newer, and it only edits `sudo_local`. It saves a dated backup copy each time.

---

## 11. Tab completion: `mo completion`

**What it does.** Makes the Tab key finish command names in Terminal.

**Options.** `bash`, `zsh` or `fish` prints the setup text; no word sets it up for your Terminal; `-n` previews.

**What it deletes / changes.** Adds lines to your Terminal settings file (`~/.zshrc` or `~/.bash_profile`), or adds files for fish. Old Mole lines are replaced.

**In SweeperA: changed.** `sweepera completion`
- zsh and bash only. No fish, no printed setup text.
- Adds 3 lines to `~/.zshrc` or `~/.bash_profile` after saving a backup copy.
- It asks first. In preview mode (or with `--dry-run`) it only says what it would add.

---

## 12. Update: `mo update`

**What it does.** Downloads and installs the newest Mole.

**Options.** `--force` or `-f` (reinstall even if up to date), `--nightly` (newest test version).

**What it deletes / changes.** Replaces Mole's own files (through Homebrew if you installed it that way). May need the password.

**In SweeperA: changed.** `sweepera update` only tells you how: download the new version, open its folder in Terminal and run `bash install.sh`. Your protected list, settings and history are kept. SweeperA never goes online by itself.

---

## 13. Remove the cleaner: `mo remove`

**What it does.** Removes Mole from the Mac.

**Options.** `--dry-run` or `-n`.

**What it deletes / changes.** Runs Homebrew's uninstall if needed. Deletes Mole's launchers and its cache folder for good. Removes its Tab completion lines. Moves its settings folder (`~/.config/mole`) to the Trash. Keeps its logs.

**In SweeperA: changed.** `sweepera remove`
- Moves the `sweepera` command, the SweeperA app, its settings folder (protected list, settings, undo records) and its log folder (history) to the Trash, in one "SweeperA (date)" folder.
- Removes its lines from `~/.zshrc` and `~/.bash_profile` (backup kept).
- Asks first. In preview mode (or with `--dry-run`) it only shows what it would move. After removal, `sweepera undo` is gone too; you can still drag items back from the Trash by hand.

---

## 14. History: `mo history`

**What it does.** Shows Mole's recent sessions and a list of what it deleted.

**Options.** `--json` (as data), `--limit N` (how many, 1 to 200, normally 20).

**What it deletes / changes.** Nothing.

**In SweeperA: changed.** `sweepera history` shows the last 60 runs: when, which command, how many items, size, and the Trash folder. No options. In the app: the Undo tab lists every past run, with **Put back**.

---

## 15. Help and version: `mo --help`, `mo --version`

**What it does.** `mo --help` (or `mo help`, `-h`) lists the commands with examples. `mo --version` (or `mo version`, `-V`) prints the Mole version, macOS version, chip type, kernel, System Integrity Protection, free space, install method and shell. Each command also has its own `-h`.

**What it deletes / changes.** Nothing.

**In SweeperA: same.** `sweepera help` (or `-h`, `--help`), and `-h` after any command. `sweepera --version` (or `version`, `-v`, `-V`) prints the SweeperA version, macOS version, chip type, free space and where SweeperA is installed.

---

## 16. Settings files and logs

| Mole file | What it is | SweeperA |
|---|---|---|
| `~/.config/mole/whitelist` | Things clean (and purge, slim) must skip | `~/Library/Application Support/SweeperA/protected.txt`, edited with `sweepera protect`. Used by every command. |
| `~/.config/mole/whitelist_optimize` | Optimize tasks to skip | None. Untick the task instead. |
| `~/.config/mole/purge_paths` | Folders purge searches | `purge-paths.txt` in the same SweeperA folder (`sweepera purge --paths`). |
| `~/.config/mole/status_prefs` | Status display choices | None. |
| `~/.config/mole/clean-list.txt` | List from a clean preview | `~/Library/Logs/SweeperA/last-preview.txt` (from every list, not just clean). |
| `install_channel`, `~/.cache/mole/...` | Update and speed-up data | None. |
| `~/Library/Logs/mole/operations.log`, `deletions.log`, `mole.log` | What Mole did and deleted | `~/Library/Logs/SweeperA/history.log`; items that could not be moved go to `not-moved.log`. |
| Debug log | Extra detail with `--debug` | `~/Library/Logs/SweeperA/debug.log`. |
| `/etc/pam.d/sudo_local` | Touch ID setting | Same file. |
| `/Library/MoleTrashStaging` | A system folder Mole uses to move admin files to the Trash | None. SweeperA moves admin files after one password prompt. |
| Hidden switches (environment variables, e.g. `MOLE_DELETE_MODE`) | Change behaviour without options | None for normal use. Preview mode is saved in `settings.txt`. |
| (none) | Undo records | `~/Library/Application Support/SweeperA/runs/`, one file per run. |

---

## 17. Only in SweeperA

**Undo: `sweepera undo`**
- Shows past runs, newest first. Pick one, confirm, and its items go back where they were. `sweepera undo --last` picks the newest run.
- If something new already sits in an item's place, that item is skipped.
- Items on another drive that Finder had to move: open the Trash, right-click them and choose Put Back.
- Items are gone for good once the Trash is emptied.
- Settings changes and database changes (from optimize) are not undone. Neither is slim (see section 9).
- In the app, the Undo tab lists every run with **Put back**. There is no Undo pop-up right after a run: a short note says how much moved, **Undo** in the sidebar glows and keeps a small dot until you open it, and a message only appears if something could not be moved.

**Empty the Trash: `sweepera empty-trash`**
- Lists SweeperA's folders in your Trash and how much space they hold, then asks you to confirm. It can't be undone. It shows free space before and after.
- Only SweeperA's own folders. Anything else in your Trash is left alone (Finder's Empty Trash is there for that).
- Preview mode is respected.
- It only clears SweeperA folders in your home Trash, not those on external drives.

**Protected list: `sweepera protect`**
- Show, add, remove, or edit the list in TextEdit. One file or folder per line. `~` and `*` work, for example `~/Library/Caches/com.adobe.*`.
- Every command skips anything on it. `sweepera clean --whitelist` and `sweepera optimize --whitelist` open it too.

**Preview mode**
- On at the start, in the menu and the app. Turn it off in the main menu (it asks first).
- While on, clean, uninstall, optimize, purge, installer, analyze, slim, touchid, empty-trash, completion and remove only show what they would do.
- Undo and protect still work in preview mode, because they only put things back or change SweeperA's own list. Undo asks first.

**Never-touch list**: built in and can't be changed. See "How `sweepera clean` works" in section 2.

---

## Appendix: row-by-row map of `mo clean`

Every row code of Mole's clean, and what SweeperA shows for it. Rows with the same result are grouped. "(unticked)" means the row starts unticked; "(password, unticked)" means it needs the admin password and starts unticked. Everything that is offered goes to the Trash.

| Mole row(s) | In SweeperA |
|---|---|
| SYS-01 | System caches (old temp and log files) (password, unticked) |
| SYS-02 | System crash reports (password, unticked) |
| SYS-03 | System logs (password, unticked) |
| SYS-04 to SYS-05 | Third-party system logs (password, unticked) |
| SYS-06 | Old macOS installers (password, unticked) |
| SYS-07 | Browser code-signature copies |
| SYS-08 | Rebuildable system caches (password, unticked) |
| SYS-09 | Graphics (GPU) caches |
| SYS-10 | Old wallpaper downloads |
| SYS-11 to SYS-14 | Left out: system databases in /private/var/db, too risky |
| USR-01 | App caches (all other apps) |
| USR-02 | App logs |
| USR-03 | Left out: emptying the Trash is its own command (`sweepera empty-trash`) |
| USR-04 to USR-05 | Recent items lists (unticked) |
| USR-06 | Old Mail attachments (30+ days) |
| USR-07 | Finder .DS_Store files (unticked) |
| APP-01 | Saved window states |
| APP-02 | Photo analysis cache |
| APP-03 | Apple ID cache |
| APP-04 | WebKit network cache |
| APP-05 | Diagnostic reports |
| APP-06 | QuickLook thumbnails |
| APP-07 | QuickLook cache |
| APP-08 | Icon services cache |
| APP-09 | Safari incomplete downloads |
| APP-10 | Chrome incomplete downloads |
| APP-11 | Partial incomplete downloads |
| APP-12 | Identity caches |
| APP-13 | Siri suggestions cache |
| APP-14 | Address Book photo cache |
| APP-15 | Crash reporter data (30+ days) |
| APP-16 | Messages sticker cache |
| APP-17 | Messages preview attachment cache |
| APP-18 | Messages preview sticker cache |
| APP-19 | Wallpaper agent cache (unticked) |
| APP-20 | Media analysis cache |
| APP-21 | Media analysis temp files |
| APP-22 | App Store cache |
| APP-23 | Apple Configurator temp files |
| APP-24 | Wallpaper aerials temp files |
| APP-25 | Geod temp files |
| APP-26 | Stocks cache |
| APP-27 | MacOS Help system cache |
| APP-28 | Maps geo tile cache |
| APP-29 | Memoji picker cache |
| APP-30 | Music album art cache |
| APP-31 | CoreDevice service cache |
| APP-32 | Apple Intelligence extension cache |
| APP-33 | Apple Media Services temp files |
| APP-34 | Apple Media Services cache |
| APP-35 | Duet Expert cache |
| APP-36 | Parsecd cache |
| APP-37 | Apple Python cache |
| APP-38 | Sandboxed app caches |
| APP-39 | Group Containers logs and caches |
| APP-40 | Handoff clipboard cache |
| BRW-01 | Safari caches |
| BRW-02 to BRW-16 | Google Chrome caches |
| BRW-17 | "Chrome website offline data (Service Workers)", starts unticked (no kept-websites list) |
| BRW-18 to BRW-19 | Google Updater caches |
| BRW-20 | Chromium caches |
| BRW-21 | Microsoft Edge caches |
| BRW-22 | Ardia caches |
| BRW-23 to BRW-24 | Arc caches |
| BRW-25 to BRW-26 | Dia caches |
| BRW-27 to BRW-29 | Brave caches |
| BRW-30 | Helium caches |
| BRW-31 | Yandex caches |
| BRW-32 to BRW-33 | Firefox caches |
| BRW-34 | Opera caches |
| BRW-35 to BRW-36 | Vivaldi caches |
| BRW-37 | Comet caches |
| BRW-38 | Orion caches |
| BRW-39 | Zen caches |
| BRW-40 to BRW-42 | Left out: old versions inside the browser app (the browser removes them itself) |
| BRW-43 | "Old Edge updater files" (newest kept) |
| BRW-44 to BRW-45 | QQ Browser caches |
| BRW-46 to BRW-47 | BrowserOS caches |
| CLD-01 | Dropbox cache |
| CLD-02 | Google Drive cache |
| CLD-03 | Baidu Netdisk cache |
| CLD-04 | Baidu Netdisk code cache |
| CLD-05 | Alibaba Cloud cache |
| CLD-06 | Box cache |
| CLD-07 | OneDrive cache |
| OFF-01 | Microsoft Word cache |
| OFF-02 | Microsoft Word container cache |
| OFF-03 | Microsoft Word temp files |
| OFF-04 | Microsoft Word container logs |
| OFF-05 | Microsoft Excel cache |
| OFF-06 | Microsoft Excel container cache |
| OFF-07 | Microsoft Excel temp files |
| OFF-08 | Microsoft Excel container logs |
| OFF-09 | Microsoft PowerPoint cache |
| OFF-10 | Microsoft Outlook cache |
| OFF-11 | Apple iWork cache |
| OFF-12 | WPS Office cache |
| OFF-13 | Thunderbird cache |
| OFF-14 | Apple Mail cache |
| DEV-01 | Not run. The same folder is offered as "Npm cache" (DEV-02) |
| DEV-02 | Npm cache |
| DEV-03 | Npm logs |
| DEV-04 | Npm prebuilds |
| DEV-05 | Tip only: `pnpm store prune` |
| DEV-06 | Pnpm metadata cache |
| DEV-07 | Corepack cache |
| DEV-08 | Bun cache |
| DEV-09 | Tnpm cache directory |
| DEV-10 | Tnpm logs |
| DEV-11 | Yarn v1 cache |
| DEV-12 | Not run, no tip. pip's cache folder is offered in "App caches (all other apps)" |
| DEV-13 | Pyenv cache |
| DEV-14 | Poetry cache |
| DEV-15 | Poetry artifacts cache |
| DEV-16 | Poetry package cache |
| DEV-17 | Uv cache |
| DEV-18 | Ruff cache |
| DEV-19 | MyPy cache |
| DEV-20 | Pytest cache |
| DEV-21 | PyInstaller binary cache |
| DEV-22 | Tip only: `conda clean --index-cache --tarballs --logfiles` |
| DEV-23 | Not run, no tip |
| DEV-24 | Tip only: `go clean -modcache` |
| DEV-25 | Not run. Go's build cache folder is offered in "App caches (all other apps)" |
| DEV-26 | Mise cache |
| DEV-27 | Rust cargo cache |
| DEV-28 | Rustup downloads cache |
| DEV-29 | Rbenv download cache |
| DEV-30 | Gem spec cache |
| DEV-31 | Gem package cache |
| DEV-32 | Ruby Bundler cache |
| DEV-33 | CPAN build artifacts |
| DEV-34 | Tip only: `docker builder prune` |
| DEV-35 | Docker BuildX cache |
| DEV-36 | Tip only: `gh config clear-cache` |
| DEV-37 | Kubernetes cache |
| DEV-38 | Container storage temp |
| DEV-39 | Google Cloud logs |
| DEV-40 | Azure CLI logs |
| DEV-41 | Tip only: `nix-store --gc` |
| DEV-42 | Oh My Zsh cache |
| DEV-43 | Pre-commit cache |
| DEV-44 | TypeScript cache |
| DEV-45 | Electron cache |
| DEV-46 | Node-gyp cache |
| DEV-47 | Node-gyp build cache |
| DEV-48 | Turbo cache |
| DEV-49 | Vite cache |
| DEV-50 | Vite global cache |
| DEV-51 | Webpack cache |
| DEV-52 | Parcel cache |
| DEV-53 | ESLint cache |
| DEV-54 | Prettier cache |
| DEV-55 to DEV-58 | Left out here: `sweepera purge` handles project folders |
| DEV-59 | Xcode documentation cache (old) (password, unticked) |
| DEV-60 | Xcode Simulator system cache (password, unticked) |
| DEV-61 | Xcode XCTestDevices test data |
| DEV-62 | Tip only: `xcrun simctl delete unavailable` |
| DEV-63 | Xcode device support (old versions) |
| DEV-64 to DEV-65 | Xcode device support caches and logs |
| DEV-66 | Simulator runtime cache |
| DEV-67 | Android Studio cache |
| DEV-68 | Android build cache |
| DEV-69 | Android SDK cache |
| DEV-70 | Xcode Interface Builder cache |
| DEV-71 | Swift package manager cache |
| DEV-72 | Swift package manager library cache |
| DEV-73 | Expo Go cache |
| DEV-74 | Expo Android APK cache |
| DEV-75 | Expo iOS simulator app cache |
| DEV-76 | Expo native modules cache |
| DEV-77 | Expo schema cache |
| DEV-78 | Expo template cache |
| DEV-79 | Expo versions cache |
| DEV-80 | Gradle build cache (unticked) |
| DEV-81 | Gradle notifications cache |
| DEV-82 | Gradle daemon and worker files (unticked) |
| DEV-83 | Left out: JetBrains is protected (Mole protects it by default too) |
| DEV-84 | JetBrains IDE logs |
| DEV-85 | Claude Code old versions |
| DEV-86 to DEV-87 | Cursor Agent old versions |
| DEV-88 | GitHub Copilot CLI old versions |
| DEV-89 | Claude Desktop old Claude Code copies |
| DEV-90 | Left out: SweeperA never stops programs |
| DEV-91 | Leftover test-browser profiles |
| DEV-92 | PHP Composer cache (legacy) |
| DEV-93 | PHP Composer cache |
| DEV-94 | NuGet HTTP cache |
| DEV-95 | NuGet plugins cache |
| DEV-96 | Dart analysis cache |
| DEV-97 | Bazel cache |
| DEV-98 | Zig cache |
| DEV-99 | Clang module cache |
| DEV-100 | Terraform cache |
| DEV-101 | Grafana cache |
| DEV-102 | Jenkins workspace cache |
| DEV-103 | GitLab Runner cache |
| DEV-104 | GitHub Actions cache |
| DEV-105 | CircleCI cache |
| DEV-106 | SonarQube cache |
| DEV-107 | Sequel Ace cache |
| DEV-108 | Sequel Pro cache |
| DEV-109 | Redis Desktop Manager cache |
| DEV-110 | Navicat cache |
| DEV-111 | DBeaver cache |
| DEV-112 | Redis Insight cache |
| DEV-113 | Postman partition caches |
| DEV-114 | Postman cache |
| DEV-115 | Insomnia cache |
| DEV-116 | TablePlus cache |
| DEV-117 | Paw API cache |
| DEV-118 | Charles Proxy cache |
| DEV-119 | Proxyman cache |
| DEV-120 | Curl cache |
| DEV-121 | Wget cache |
| DEV-122 | MacOS curl cache |
| DEV-123 | MacOS wget cache |
| DEV-124 | Unity cache |
| DEV-125 | MongoDB Compass cache |
| DEV-126 | GitHub Desktop cache |
| DEV-127 | Sentry crash reports |
| DEV-128 | KSCrash reports |
| DEV-129 | Crashlytics data |
| DEV-130 | Antigravity cache |
| DEV-131 | Antigravity browser cache |
| DEV-132 | Agent-browser old Chrome copies |
| DEV-133 | Filo cache |
| DEV-134 | Claude cache |
| DEV-135 | Qoder cache |
| DEV-136 | Prisma cache |
| DEV-137 | OpenCode cache |
| DEV-138 | Codex Desktop cache |
| DEV-139 | T3 Code caches |
| DEV-140 | Left out: needs Codex's own "which version is in use" checks |
| DEV-141 | Codex Desktop stale update staging |
| DEV-142 | Left out: needs Codex's own "which version is in use" checks |
| DEV-143 | "Codex crash reports (30+ days)" |
| DEV-144 | Left out: needs Codex's own "which version is in use" checks |
| DEV-145 to DEV-146 | Cursor Agent logs (7+ days) |
| DEV-147 | Chrome DevTools MCP browser cache |
| DEV-148 | Wondershare installer payload |
| DEV-149 | Hex cache |
| DEV-150 | Opam cache |
| DEV-151 | Simulator cache |
| DEV-152 | Simulator temp files |
| DEV-153 | Left out: needs a check of each simulator's state |
| DEV-154 | CoreSimulator logs |
| DEV-155 | Xcode cache |
| DEV-156 | Xcode build products |
| DEV-157 | Xcode DerivedData |
| DEV-158 | Instruments unsaved traces |
| DEV-159 | VS Code caches |
| DEV-160 | Sublime Text cache |
| DEV-161 | Zed cache |
| DEV-162 | Zed npm cache |
| DEV-163 | Zed logs |
| DEV-164 | Left out: needs the editor's own list of old extensions |
| DEV-165 | CodeBuddy Extension cache |
| DEV-166 | CodeBuddy Extension logs |
| DEV-167 | CodeBuddy CN cache |
| DEV-168 | Cursor caches |
| DEV-169 | Homebrew cache |
| DEV-170 | Tip only: `brew cleanup --prune=30` |
| DEV-171 | Homebrew service logs (7+ days) |
| GUI-01 | Discord cache |
| GUI-02 | Legcord cache |
| GUI-03 | Vesktop cache |
| GUI-04 | Slack cache |
| GUI-05 | Zoom cache |
| GUI-06 | WeChat cache |
| GUI-07 | Telegram cache |
| GUI-08 | Microsoft Teams cache |
| GUI-09 | WhatsApp cache |
| GUI-10 | Skype cache |
| GUI-11 | Tencent Meeting cache |
| GUI-12 | WeCom cache |
| GUI-13 | QQ cache |
| GUI-14 | Feishu cache |
| GUI-15 to GUI-16 | Feishu / Lark cache |
| GUI-17 | Notion Service Worker |
| GUI-18 | Notion web cache |
| GUI-19 | Microsoft Teams legacy cache |
| GUI-20 to GUI-23 | WeChat caches and logs |
| GUI-24 to GUI-28 | WeCom caches and logs |
| GUI-29 | DingTalk iDingTalk cache |
| GUI-30 | AliLang security component |
| GUI-31 | DingTalk logs |
| GUI-32 | DingTalk holmes logs |
| GUI-33 | ChatGPT cache |
| GUI-34 | Claude desktop cache |
| GUI-35 | Claude logs |
| GUI-36 | LM Studio cache |
| GUI-37 | Sketch cache |
| GUI-38 | Sketch app cache |
| GUI-39 | Adobe caches |
| GUI-40 | Adobe app caches |
| GUI-41 | Figma cache |
| GUI-42 | Adobe Media Cache (Premiere/After Effects rebuild it) |
| GUI-43 | ScreenFlow cache |
| GUI-44 | Final Cut Pro cache |
| GUI-45 | DaVinci Resolve cache |
| GUI-46 | DaVinci Resolve CacheClip (rebuilt when needed) |
| GUI-47 | Premiere Pro cache |
| GUI-48 | JianyingPro generated cache |
| GUI-49 | Blender cache |
| GUI-50 | Cinema 4D cache |
| GUI-51 | Autodesk caches |
| GUI-52 | SketchUp cache |
| GUI-53 | Left out: needs a check of which Fusion version is in use |
| GUI-54 | MiaoYan cache |
| GUI-55 | Klee cache |
| GUI-56 | Klee desktop cache |
| GUI-57 | Ora browser cache |
| GUI-58 | Filo cache |
| GUI-59 | Flomo cache |
| GUI-60 | Quark video cache |
| GUI-61 | NetNewsWire cache |
| GUI-62 | MindNode cache |
| GUI-63 | Kaku cache |
| GUI-64 | Spacedrive thumbnail cache |
| GUI-65 | Folo cache |
| GUI-66 | Futu update downloads |
| GUI-67 | Apple Music cache |
| GUI-68 | Apple Podcasts cache |
| GUI-69 to GUI-72 | Podcasts cache |
| GUI-73 | Apple TV cache |
| GUI-74 | Plex cache |
| GUI-75 | NetEase Music cache |
| GUI-76 | QQ Music cache |
| GUI-77 | QQ Music Mac cache |
| GUI-78 to GUI-82 | QQ Music cache |
| GUI-83 | Kugou Music cache |
| GUI-84 | Kuwo Music cache |
| GUI-85 | IINA cache |
| GUI-86 | VLC cache |
| GUI-87 | MPV cache |
| GUI-88 | IQIYI cache |
| GUI-89 to GUI-92 | Tencent Video cache |
| GUI-93 | Bilibili cache |
| GUI-94 | Douyu cache |
| GUI-95 | Huya cache |
| GUI-96 | SenPlayer video cache |
| GUI-97 | Stremio cache |
| GUI-98 | Stremio server cache |
| GUI-99 | Aria2 cache |
| GUI-100 | Transmission cache |
| GUI-101 | QBittorrent cache |
| GUI-102 | Downie cache |
| GUI-103 | Folx cache |
| GUI-104 | Pacifist cache |
| GUI-105 | NeatDM old downloads |
| GUI-106 | Steam cache |
| GUI-107 | Steam web cache |
| GUI-108 | Steam app cache |
| GUI-109 | Steam depot cache |
| GUI-110 | Steam shader cache |
| GUI-111 | Steam logs |
| GUI-112 | Epic Games cache |
| GUI-113 | Battle.net cache |
| GUI-114 | Battle.net app cache |
| GUI-115 | EA Origin cache |
| GUI-116 | GOG Galaxy cache |
| GUI-117 | Riot Games cache |
| GUI-118 | Minecraft logs |
| GUI-119 | Minecraft crash reports |
| GUI-120 | Minecraft web cache |
| GUI-121 | Minecraft web cache 2 |
| GUI-122 | Lunar Client game cache |
| GUI-123 | Lunar Client launcher cache |
| GUI-124 | Lunar Client logs |
| GUI-125 | Lunar Client offline logs |
| GUI-126 | Lunar Client offline file logs |
| GUI-127 | PCSX2 cache |
| GUI-128 | PCSX2 shader cache |
| GUI-129 | PCSX2 logs |
| GUI-130 to GUI-131 | RPCS3 cache and logs |
| GUI-132 | Youdao Dictionary cache |
| GUI-133 | Eudict cache |
| GUI-134 | Bob Translation cache |
| GUI-135 | CleanShot cache |
| GUI-136 | Camo cache |
| GUI-137 | Xnip cache |
| GUI-138 | Spark cache |
| GUI-139 | Airmail cache |
| GUI-140 | Todoist cache |
| GUI-141 | Any.do cache |
| GUI-142 | Zsh completion cache |
| GUI-143 | Less history |
| GUI-144 | Vim temporary files |
| GUI-145 | Wget HSTS cache |
| GUI-146 | Cacher logs |
| GUI-147 | Kite logs |
| GUI-148 | Warp cache |
| GUI-149 | Warp log |
| GUI-150 | Warp Sentry crash reports |
| GUI-151 | Ghostty cache |
| GUI-152 | Input Source Pro cache |
| GUI-153 | WakaTime cache |
| GUI-154 | WeType image cache |
| GUI-155 | WeType dict update cache |
| GUI-156 | Mihomo-party cache |
| GUI-157 | Stash cache |
| GUI-158 | Notion cache |
| GUI-159 | Obsidian cache |
| GUI-160 | Logseq cache |
| GUI-161 | Bear cache |
| GUI-162 | Evernote cache |
| GUI-163 | Yinxiang Note cache |
| GUI-164 | Alfred cache |
| GUI-165 | The Unarchiver cache |
| GUI-166 | TeamViewer cache |
| GUI-167 | AnyDesk cache |
| GUI-168 | ToDesk cache |
| GUI-169 | Sunlogin cache |
| GUI-170 | Update package leftovers |
| VIR-01 | VMware Fusion cache |
| VIR-02 | Parallels cache |
| VIR-03 | UTM app cache |
| VIR-04 | UTM sandbox cache |
| VIR-05 | UTM temporary files |
| VIR-06 | VirtualBox cache |
| VIR-07 | Lima download cache |
| VIR-08 | Vagrant temporary files |
| VIR-09 | Tip only: `tart prune --older-than 30` |
| ASUP-01 to ASUP-02 | App web caches (Code Cache, GPUCache...) |
| ORP-01 to ORP-04 | Leftovers of deleted apps (unticked) |
| ORP-05 to ORP-06 | Background services of deleted apps (password, unticked) |
| ORP-07 | Left out: admin helper programs, too risky |
| ORP-08 | Left out: empty CleanMyMac stub folders |
| ASI-01 | Rosetta 2 cache (password, unticked) |
| ASI-02 | Rosetta 2 user cache |
| ASI-03 | Apple Silicon media service cache |
| FW-01 to FW-02 | Old iPhone/iPad software updates (.ipsw) |
| TM-01 to TM-02 | Left out: Time Machine backups can't go to the Trash |
| EXT-01 | External drive: Temporary items folder |
| EXT-02 | External drive: Mac "._" side files (unticked) |
| EXT-03 | External drive: .DS_Store files (unticked) |
