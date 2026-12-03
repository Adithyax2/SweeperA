// =============================================================================
//  SweeperA: the Mac window.
//
//  This is only a small "shell". It opens a window, shows ui/app.html in it,
//  and runs the "sweepera" script (inside the app) when the page asks.
//  All the cleaning rules and every safety check live in that script:
//  this file cannot move or delete anything by itself.
//
//  Build it on a Mac with:   bash make-app.sh
//  (needs Apple's free Command Line Tools:  xcode-select --install)
// =============================================================================
import Cocoa
import WebKit
import UniformTypeIdentifiers
import QuickLookThumbnailing

/// The requests the page may send (the first word after "sweepera api").
/// Anything else is refused before the script is even started.
let allowedRequests: Set<String> = [
    "info", "set-preview", "scan", "apply", "trash-path", "apps",
    "optimize-list", "optimize-run", "analyze", "status", "runs", "undo",
    "trash-folders", "empty-trash", "reveal", "open-trash", "open-preview-list", "open-fda",
    "files", "trash-files",
]

/// "#f5f5f7" -> a colour (used to match the window to the page while it loads).
func colorFromHex(_ hex: String) -> NSColor? {
    var s = hex.trimmingCharacters(in: .whitespaces)
    if s.hasPrefix("#") { s.removeFirst() }
    guard s.count == 6, let v = UInt32(s, radix: 16) else { return nil }
    return NSColor(srgbRed: CGFloat((v >> 16) & 0xff) / 255.0,
                   green: CGFloat((v >> 8) & 0xff) / 255.0,
                   blue: CGFloat(v & 0xff) / 255.0,
                   alpha: 1.0)
}

/// A picture as a small square PNG the page can show (the whole picture fits inside).
func pngDataURL(_ image: NSImage, px: Int) -> String? {
    guard px > 0, image.size.width > 0, image.size.height > 0,
          let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px,
                                     bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                     colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return nil }
    rep.size = NSSize(width: px, height: px)
    let side = CGFloat(px)
    let scale = min(side / image.size.width, side / image.size.height)
    let w = image.size.width * scale, h = image.size.height * scale
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    image.draw(in: NSRect(x: (side - w) / 2, y: (side - h) / 2, width: w, height: h),
               from: NSRect.zero, operation: .sourceOver, fraction: 1.0)
    NSGraphicsContext.restoreGraphicsState()
    guard let png = rep.representation(using: .png, properties: [:]) else { return nil }
    return "data:image/png;base64," + png.base64EncodedString()
}

/// An app's icon as a small PNG picture the page can show.
func appIconDataURL(_ path: String) -> String? {
    guard path.hasPrefix("/"), path.hasSuffix(".app"), FileManager.default.fileExists(atPath: path) else { return nil }
    return pngDataURL(NSWorkspace.shared.icon(forFile: path), px: 64)
}

/// The top 52 points of the window work as its title bar: drag to move it,
/// double-click to zoom (or minimize, if that is your Mac's setting).
/// The page only shows text there, never buttons.
final class TitleBarStrip: NSView {
    override var mouseDownCanMoveWindow: Bool { return true }
    override func mouseDown(with event: NSEvent) {
        if event.clickCount == 2 {
            let action = UserDefaults.standard.string(forKey: "AppleActionOnDoubleClick") ?? "Maximize"
            if action == "Minimize" {
                window?.performMiniaturize(nil)
            } else if action != "None" {
                window?.performZoom(nil)
            }
        } else {
            window?.performDrag(with: event)
        }
    }
}

/// Apps dragged onto the window. The page itself never takes drops: this only reads
/// where the dragged apps are and tells the page, which shows the app and every file
/// that belongs to it and asks before anything moves. Dropping moves nothing by itself.
final class AppDrops {
    var onHover: (([String]?) -> Void)?   // paths of the apps being dragged; nil when the drag leaves
    var onDrop: (([String]) -> Void)?

    /// The .app folders in what is being dragged (other files are ignored).
    static func appPaths(_ info: NSDraggingInfo) -> [String] {
        let options: [NSPasteboard.ReadingOptionKey: Any] = [.urlReadingFileURLsOnly: true]
        let objects = info.draggingPasteboard.readObjects(forClasses: [NSURL.self], options: options) ?? []
        return objects.compactMap { item -> String? in
            guard let url = item as? NSURL else { return nil }
            // Finder may hand over a "file reference" (file:///.file/id=...): turn it into the real path.
            let fileURL = url.filePathURL ?? (url as URL)
            return fileURL.standardizedFileURL.path
        }.filter { $0.lowercased().hasSuffix(".app") }
    }

    /// No "+" badge: the app is not copied anywhere.
    static func operation(_ info: NSDraggingInfo) -> NSDragOperation {
        return info.draggingSourceOperationMask.contains(.generic) ? .generic : .copy
    }

    func entered(_ info: NSDraggingInfo) -> NSDragOperation {
        let apps = AppDrops.appPaths(info)
        onHover?(apps)
        return apps.isEmpty ? [] : AppDrops.operation(info)
    }

    func updated(_ info: NSDraggingInfo) -> NSDragOperation {
        return AppDrops.appPaths(info).isEmpty ? [] : AppDrops.operation(info)
    }

    func exited() {
        onHover?(nil)
    }

    func perform(_ info: NSDraggingInfo) -> Bool {
        let apps = AppDrops.appPaths(info)
        onHover?(nil)
        guard !apps.isEmpty else { return false }
        onDrop?(apps)
        return true
    }
}

/// The view behind the page (and under the title-bar strip): takes app drops there.
final class DropView: NSView {
    var drops: AppDrops?
    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation { return drops?.entered(sender) ?? [] }
    override func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation { return drops?.updated(sender) ?? [] }
    override func draggingExited(_ sender: NSDraggingInfo?) { drops?.exited() }
    override func prepareForDragOperation(_ sender: NSDraggingInfo) -> Bool { return true }
    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool { return drops?.perform(sender) ?? false }
}

/// The page view. Drops on it never reach the page (so a dropped file can never
/// open in the window); app drops go to AppDrops instead.
final class PageView: WKWebView {
    var drops: AppDrops?
    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation { return drops?.entered(sender) ?? [] }
    override func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation { return drops?.updated(sender) ?? [] }
    override func draggingExited(_ sender: NSDraggingInfo?) { drops?.exited() }
    override func prepareForDragOperation(_ sender: NSDraggingInfo) -> Bool { return true }
    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool { return drops?.perform(sender) ?? false }
    override func concludeDragOperation(_ sender: NSDraggingInfo?) {}
    override func draggingEnded(_ sender: NSDraggingInfo) {}
}

/// The answer the page gets when something goes wrong before the script runs.
func failureAnswer(_ text: String) -> String {
    let obj: [String: Any] = ["ok": false, "error": text, "notes": [String]()]
    if let d = try? JSONSerialization.data(withJSONObject: obj, options: []), let s = String(data: d, encoding: .utf8) {
        return s
    }
    return "{\"ok\":false,\"error\":\"SweeperA could not start.\",\"notes\":[]}"
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, WKNavigationDelegate, WKScriptMessageHandlerWithReply {
    var window: NSWindow!
    var webView: WKWebView!
    var uiFolder: URL!
    var enginePath = ""
    /// How many "move to the Trash / put back" jobs are running right now.
    var busyJobs = 0
    /// Apps dragged onto the window or the Dock icon go to the page (which asks first).
    let drops = AppDrops()
    var pageReady = false
    var waitingApps: [String] = []

    // MARK: Start-up

    func applicationDidFinishLaunching(_ notification: Notification) {
        buildMenus()

        guard let res = Bundle.main.resourceURL else { return fatalProblem() }
        uiFolder = res.appendingPathComponent("ui", isDirectory: true)
        let page = uiFolder.appendingPathComponent("app.html")
        enginePath = res.appendingPathComponent("sweepera").path
        guard FileManager.default.fileExists(atPath: page.path),
              FileManager.default.fileExists(atPath: enginePath) else { return fatalProblem() }

        // Light, Dark, or Auto (follows your Mac): chosen at the bottom of the sidebar.
        applyTheme()

        // Apple-style window: the page fills it, under a see-through title bar.
        // Light or dark follows the theme above (Auto = your Mac's setting).
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1040, height: 680),
                          styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                          backing: .buffered, defer: false)
        window.title = "SweeperA"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.toolbar = NSToolbar(identifier: "SweeperAToolbar")   // empty: it only gives the taller Mac title bar
        window.toolbarStyle = .unified
        window.titlebarSeparatorStyle = .none
        let light = colorFromHex("#f5f5f7") ?? NSColor.windowBackgroundColor
        let dark = colorFromHex("#1e1e20") ?? NSColor.windowBackgroundColor
        window.backgroundColor = NSColor(name: nil) { look in
            return look.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light
        }
        window.contentMinSize = NSSize(width: 900, height: 600)
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.center()
        window.setFrameAutosaveName("SweeperAMainWindow")

        let config = WKWebViewConfiguration()
        let content = WKUserContentController()
        content.addScriptMessageHandler(self, contentWorld: .page, name: "ss")
        config.userContentController = content
        config.websiteDataStore = WKWebsiteDataStore.nonPersistent()

        let pageView = PageView(frame: NSRect(x: 0, y: 0, width: 1040, height: 680), configuration: config)
        pageView.drops = drops
        webView = pageView
        webView.navigationDelegate = self
        webView.allowsBackForwardNavigationGestures = false
        webView.allowsMagnification = false
        // Only dragged files reach the window, and only apps are taken (see AppDrops).
        webView.unregisterDraggedTypes()
        webView.registerForDraggedTypes([.fileURL])
        if webView.responds(to: NSSelectorFromString("setDrawsBackground:")) {
            webView.setValue(false, forKey: "drawsBackground")   // no white flash while the page loads
        }
        drops.onHover = { [weak self] paths in self?.tellPage("dropHover", paths) }
        drops.onDrop = { [weak self] paths in self?.openApps(paths) }
        let box = DropView(frame: NSRect(x: 0, y: 0, width: 1040, height: 680))
        box.drops = drops
        box.registerForDraggedTypes([.fileURL])
        webView.frame = box.bounds
        webView.autoresizingMask = [.width, .height]
        box.addSubview(webView)
        let strip = TitleBarStrip(frame: NSRect(x: 0, y: box.bounds.height - 52, width: box.bounds.width, height: 52))
        strip.autoresizingMask = [.width, .minYMargin]
        box.addSubview(strip)   // on top of the page
        window.contentView = box
        webView.loadFileURL(page, allowingReadAccessTo: uiFolder)

        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func fatalProblem() {
        let a = NSAlert()
        a.messageText = "SweeperA is incomplete"
        a.informativeText = "Some of its files are missing from the app. Please download SweeperA again. Nothing was changed."
        a.addButton(withTitle: "Quit")
        a.runModal()
        NSApp.terminate(nil)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }

    /// While items are being moved, closing or quitting asks first. True = go ahead.
    var quitConfirmed = false
    func okToStopWhileBusy() -> Bool {
        if busyJobs == 0 || quitConfirmed { return true }
        let a = NSAlert()
        a.messageText = "SweeperA is still working"
        a.informativeText = "It is moving items right now. Please wait until it shows the result.\n\nIf you quit anyway, the move should still finish in the background, but you won't see the result here. Anything that was moved shows in the Undo tab next time."
        a.addButton(withTitle: "Wait")
        a.addButton(withTitle: "Quit Anyway")
        quitConfirmed = (a.runModal() == .alertSecondButtonReturn)
        return quitConfirmed
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        return okToStopWhileBusy()
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        return okToStopWhileBusy() ? .terminateNow : .terminateCancel
    }

    // MARK: Theme: Light, Dark, or Auto (follows the Mac)

    /// Only for automatic screenshots:  open SweeperA.app --args -SweeperALook dark
    var screenshotLook: String? {
        let look = UserDefaults.standard.string(forKey: "SweeperALook")
        return (look == "dark" || look == "light") ? look : nil
    }

    func applyTheme() {
        let look = screenshotLook ?? UserDefaults.standard.string(forKey: "SweeperATheme") ?? "auto"
        switch look {
        case "light": NSApp.appearance = NSAppearance(named: .aqua)
        case "dark": NSApp.appearance = NSAppearance(named: .darkAqua)
        default: NSApp.appearance = nil   // follow System Settings > Appearance
        }
    }

    /// "light", "dark" or "auto" saves the choice; "get" only reads it.
    func setTheme(_ choice: String) -> String {
        if choice == "light" || choice == "dark" || choice == "auto" {
            UserDefaults.standard.set(choice, forKey: "SweeperATheme")
            applyTheme()
        }
        // While a screenshot look is forced, the page just follows the window.
        if screenshotLook != nil { return "auto" }
        let saved = UserDefaults.standard.string(forKey: "SweeperATheme") ?? "auto"
        return (saved == "light" || saved == "dark") ? saved : "auto"
    }

    // MARK: Choosing apps or a folder with the "+" and "Choose Folder" buttons

    /// Shows Apple's Open panel. It only gives the page the paths you chose:
    /// the page then shows what goes with them and asks before anything moves.
    func pick(_ what: String, replyHandler: @escaping (Any?, String?) -> Void) {
        guard let window = window, what == "apps" || what == "folder" else {
            return replyHandler(nil, "SweeperA refused this request.")
        }
        let panel = NSOpenPanel()
        panel.canCreateDirectories = false
        panel.resolvesAliases = true
        panel.prompt = "Choose"
        if what == "apps" {
            panel.message = "Choose the apps to uninstall. Nothing moves until you say so."
            panel.canChooseFiles = true
            panel.canChooseDirectories = false
            panel.allowsMultipleSelection = true
            panel.allowedContentTypes = [.applicationBundle]
            panel.directoryURL = URL(fileURLWithPath: "/Applications", isDirectory: true)
        } else {
            panel.message = "Choose a folder. SweeperA only looks at it and sorts the files by type."
            panel.canChooseFiles = false
            panel.canChooseDirectories = true
            panel.allowsMultipleSelection = false
            panel.directoryURL = FileManager.default.homeDirectoryForCurrentUser
        }
        panel.beginSheetModal(for: window) { result in
            let paths = result == .OK ? panel.urls.map { $0.standardizedFileURL.path } : []
            replyHandler(paths, nil)
        }
    }

    // MARK: Small previews of files (Quick Look), for the Files tab

    /// A Quick Look thumbnail of a file (a frame of a video, a page of a PDF,
    /// a picture), or its Finder icon when there is none. Only reads the file.
    func thumbnail(_ path: String, replyHandler: @escaping (Any?, String?) -> Void) {
        guard path.hasPrefix("/"), path.utf8.count <= 4096, FileManager.default.fileExists(atPath: path) else {
            return replyHandler(nil, nil)
        }
        let points: CGFloat = 48
        let scale = window?.backingScaleFactor ?? 2
        let px = Int(points * scale)
        let request = QLThumbnailGenerator.Request(fileAt: URL(fileURLWithPath: path),
                                                   size: CGSize(width: points, height: points),
                                                   scale: scale, representationTypes: .all)
        QLThumbnailGenerator.shared.generateBestRepresentation(for: request) { rep, _ in
            DispatchQueue.main.async {
                let image = rep?.nsImage ?? NSWorkspace.shared.icon(forFile: path)
                replyHandler(pngDataURL(image, px: px), nil)
            }
        }
    }

    // MARK: Menus (About, Hide, Quit, Copy and Paste, Window)

    func buildMenus() {
        let main = NSMenu()

        let appItem = NSMenuItem()
        main.addItem(appItem)
        let appMenu = NSMenu(title: "SweeperA")
        let about = appMenu.addItem(withTitle: "About SweeperA", action: #selector(showAbout(_:)), keyEquivalent: "")
        about.target = self
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(withTitle: "Hide SweeperA", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        let others = appMenu.addItem(withTitle: "Hide Others", action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h")
        others.keyEquivalentModifierMask = [.command, .option]
        appMenu.addItem(withTitle: "Show All", action: #selector(NSApplication.unhideAllApplications(_:)), keyEquivalent: "")
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(withTitle: "Quit SweeperA", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu

        let editItem = NSMenuItem()
        main.addItem(editItem)
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editItem.submenu = editMenu

        let winItem = NSMenuItem()
        main.addItem(winItem)
        let winMenu = NSMenu(title: "Window")
        winMenu.addItem(withTitle: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        winMenu.addItem(withTitle: "Zoom", action: #selector(NSWindow.performZoom(_:)), keyEquivalent: "")
        winMenu.addItem(NSMenuItem.separator())
        winMenu.addItem(withTitle: "Close Window", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        winItem.submenu = winMenu

        NSApp.mainMenu = main
        NSApp.windowsMenu = winMenu
    }

    /// The About window: icon, name, version, and "Designed by Adithya.G".
    @objc func showAbout(_ sender: Any?) {
        let centred = NSMutableParagraphStyle()
        centred.alignment = .center
        let credits = NSAttributedString(string: "A safe Mac cleaner: it shows you first, moves to the Trash, and can undo.\n\nDesigned by Adithya.G",
                                         attributes: [.font: NSFont.systemFont(ofSize: 11),
                                                      .foregroundColor: NSColor.secondaryLabelColor,
                                                      .paragraphStyle: centred])
        NSApp.orderFrontStandardAboutPanel(options: [.applicationName: "SweeperA", .credits: credits])
        NSApp.activate(ignoringOtherApps: true)
    }

    // MARK: The page stays inside the app

    /// True for the files of SweeperA's own window (inside the app's "ui" folder).
    func isOurPage(_ url: URL?) -> Bool {
        guard let url = url, url.isFileURL, let ui = uiFolder else { return false }
        let folder = ui.resolvingSymlinksInPath().path
        return url.resolvingSymlinksInPath().path.hasPrefix(folder.hasSuffix("/") ? folder : folder + "/")
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else { return decisionHandler(.cancel) }
        if url.isFileURL { return decisionHandler(isOurPage(url) ? .allow : .cancel) }
        if url.scheme == "about" { return decisionHandler(.allow) }
        if let s = url.scheme?.lowercased(), s == "https" || s == "http" || s == "mailto" {
            NSWorkspace.shared.open(url)   // web links open in your normal browser
        }
        decisionHandler(.cancel)
    }

    /// Only for automatic screenshots of the app:
    ///   open SweeperA.app --args -SweeperAStartTab status
    /// opens that tab. Every tab only looks until you click something.
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        let tabs: Set<String> = ["clean", "apps", "files", "optimize", "analyze", "status", "undo"]
        if let tab = UserDefaults.standard.string(forKey: "SweeperAStartTab"), tabs.contains(tab) {
            webView.evaluateJavaScript("showTab('\(tab)')", completionHandler: nil)
        }
        pageReady = true
        let waiting = waitingApps
        waitingApps = []
        openApps(waiting)   // apps dropped on the Dock icon while SweeperA was starting
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        pageReady = false
        webView.reload()   // if the page's helper process crashes, show the page again
    }

    // MARK: Apps dropped on the window or on the Dock icon (or "Open With > SweeperA")

    func application(_ application: NSApplication, open urls: [URL]) {
        let apps = urls.filter { $0.isFileURL }
            .map { $0.standardizedFileURL.path }
            .filter { $0.lowercased().hasSuffix(".app") }
        openApps(apps)
    }

    /// Shows the dropped apps in the page. The page lists every file that goes with
    /// them and asks before anything moves; the script checks each app again.
    func openApps(_ paths: [String]) {
        guard !paths.isEmpty else { return }
        guard pageReady, webView != nil else {
            waitingApps += paths
            return
        }
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        tellPage("appsDropped", paths)
    }

    /// Calls a function of the page with a list of paths (or null).
    func tellPage(_ function: String, _ paths: [String]?) {
        guard pageReady, let webView = webView else { return }
        var json = "null"
        if let paths = paths,
           let data = try? JSONSerialization.data(withJSONObject: paths, options: []),
           let text = String(data: data, encoding: .utf8) {
            json = text
        }
        webView.evaluateJavaScript("window.\(function) && \(function)(\(json))", completionHandler: nil)
    }

    // MARK: Messages from the page

    func userContentController(_ userContentController: WKUserContentController,
                               didReceive message: WKScriptMessage,
                               replyHandler: @escaping (Any?, String?) -> Void) {
        // Only our own page (a file inside the app) may ask for anything.
        guard message.frameInfo.isMainFrame, isOurPage(webView.url),
              let body = message.body as? [String: Any] else {
            return replyHandler(nil, "SweeperA refused this request.")
        }

        if let path = body["icon"] as? String {
            return replyHandler(appIconDataURL(path), nil)
        }
        if let path = body["thumb"] as? String {
            return thumbnail(path, replyHandler: replyHandler)
        }
        if let what = body["pick"] as? String {
            return pick(what, replyHandler: replyHandler)
        }
        if let choice = body["theme"] as? String {
            return replyHandler(setTheme(choice), nil)
        }

        // Up to 1000 words (many files can be moved at once), 256 KB in all.
        guard let list = body["args"] as? [Any], !list.isEmpty, list.count <= 1000,
              let args = list as? [String],
              args.allSatisfy({ $0.utf8.count <= 4096 && !$0.contains("\u{0}") }),
              args.reduce(0, { $0 + $1.utf8.count }) <= 262_144,
              allowedRequests.contains(args[0]) else {
            return replyHandler(nil, "SweeperA refused this request.")
        }
        runEngine(args, replyHandler: replyHandler)
    }

    /// Runs:  /bin/bash <app>/Contents/Resources/sweepera api <args...>
    /// The script prints exactly one line of JSON; the page reads it.
    func runEngine(_ args: [String], replyHandler: @escaping (Any?, String?) -> Void) {
        let fm = FileManager.default
        let id = UUID().uuidString
        let outURL = fm.temporaryDirectory.appendingPathComponent("sweepera-app-\(id).out")
        let errURL = fm.temporaryDirectory.appendingPathComponent("sweepera-app-\(id).err")
        let cleanup: () -> Void = {
            _ = try? fm.removeItem(at: outURL)   // only these two small files, made just above
            _ = try? fm.removeItem(at: errURL)
        }
        guard fm.createFile(atPath: outURL.path, contents: nil, attributes: [.posixPermissions: 0o600]),
              fm.createFile(atPath: errURL.path, contents: nil, attributes: [.posixPermissions: 0o600]),
              let outHandle = try? FileHandle(forWritingTo: outURL),
              let errHandle = try? FileHandle(forWritingTo: errURL) else {
            cleanup()
            let answer: [String: Any] = ["code": 1, "out": failureAnswer("SweeperA could not make its small work files. Nothing was changed."), "err": ""]
            return replyHandler(answer, nil)
        }

        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/bash")
        p.arguments = [enginePath, "api"] + args
        var env = ProcessInfo.processInfo.environment
        env["LANG"] = "en_US.UTF-8"
        env["PATH"] = (env["PATH"].map { $0 + ":" } ?? "") + "/usr/bin:/bin:/usr/sbin:/sbin"
        p.environment = env
        p.currentDirectoryURL = fm.homeDirectoryForCurrentUser
        p.standardInput = FileHandle.nullDevice
        p.standardOutput = outHandle
        p.standardError = errHandle

        let moves = args.contains("--confirmed")
        if moves { busyJobs += 1 }

        p.terminationHandler = { proc in
            try? outHandle.close()
            try? errHandle.close()
            let out = (try? Data(contentsOf: outURL)).map { String(decoding: $0, as: UTF8.self) } ?? ""
            let err = (try? Data(contentsOf: errURL)).map { String(decoding: $0, as: UTF8.self) } ?? ""
            cleanup()
            let answer: [String: Any] = ["code": Int(proc.terminationStatus), "out": out, "err": String(err.suffix(4000))]
            DispatchQueue.main.async {
                if moves { self.busyJobs -= 1 }
                replyHandler(answer, nil)
            }
        }

        do {
            try p.run()
        } catch {
            if moves { busyJobs -= 1 }
            try? outHandle.close()
            try? errHandle.close()
            cleanup()
            let answer: [String: Any] = ["code": 127, "out": failureAnswer("SweeperA could not start its engine. Nothing was changed."), "err": "\(error)"]
            replyHandler(answer, nil)
        }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
