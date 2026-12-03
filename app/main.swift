// =============================================================================
//  SafeSweep: the Mac window.
//
//  This is only a small "shell". It opens a window, shows ui/app.html in it,
//  and runs the "safesweep" script (inside the app) when the page asks.
//  All the cleaning rules and every safety check live in that script:
//  this file cannot move or delete anything by itself.
//
//  Build it on a Mac with:   bash make-app.sh
//  (needs Apple's free Command Line Tools:  xcode-select --install)
// =============================================================================
import Cocoa
import WebKit

/// The requests the page may send (the first word after "safesweep api").
/// Anything else is refused before the script is even started.
let allowedRequests: Set<String> = [
    "info", "set-preview", "scan", "apply", "trash-path", "apps",
    "optimize-list", "optimize-run", "analyze", "status", "runs", "undo",
    "trash-folders", "empty-trash", "reveal", "open-trash", "open-preview-list", "open-fda",
]

/// "#232c4a" -> a colour (used to match the title bar to the page).
func colorFromHex(_ hex: String) -> NSColor? {
    var s = hex.trimmingCharacters(in: .whitespaces)
    if s.hasPrefix("#") { s.removeFirst() }
    guard s.count == 6, let v = UInt32(s, radix: 16) else { return nil }
    return NSColor(srgbRed: CGFloat((v >> 16) & 0xff) / 255.0,
                   green: CGFloat((v >> 8) & 0xff) / 255.0,
                   blue: CGFloat(v & 0xff) / 255.0,
                   alpha: 1.0)
}

/// An app's icon as a small PNG picture the page can show.
func appIconDataURL(_ path: String) -> String? {
    guard path.hasPrefix("/"), path.hasSuffix(".app"), FileManager.default.fileExists(atPath: path) else { return nil }
    let icon = NSWorkspace.shared.icon(forFile: path)
    let px = 64
    guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px,
                                     bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                     colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return nil }
    rep.size = NSSize(width: px, height: px)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    icon.draw(in: NSRect(x: 0, y: 0, width: px, height: px), from: NSRect.zero, operation: .copy, fraction: 1.0)
    NSGraphicsContext.restoreGraphicsState()
    guard let png = rep.representation(using: .png, properties: [:]) else { return nil }
    return "data:image/png;base64," + png.base64EncodedString()
}

/// The answer the page gets when something goes wrong before the script runs.
func failureAnswer(_ text: String) -> String {
    let obj: [String: Any] = ["ok": false, "error": text, "notes": [String]()]
    if let d = try? JSONSerialization.data(withJSONObject: obj, options: []), let s = String(data: d, encoding: .utf8) {
        return s
    }
    return "{\"ok\":false,\"error\":\"SafeSweep could not start.\",\"notes\":[]}"
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, WKNavigationDelegate, WKScriptMessageHandlerWithReply {
    var window: NSWindow!
    var webView: WKWebView!
    var uiFolder: URL!
    var enginePath = ""
    /// How many "move to the Trash / put back" jobs are running right now.
    var busyJobs = 0

    // MARK: Start-up

    func applicationDidFinishLaunching(_ notification: Notification) {
        buildMenus()

        guard let res = Bundle.main.resourceURL else { return fatalProblem() }
        uiFolder = res.appendingPathComponent("ui", isDirectory: true)
        let page = uiFolder.appendingPathComponent("app.html")
        enginePath = res.appendingPathComponent("safesweep").path
        guard FileManager.default.fileExists(atPath: page.path),
              FileManager.default.fileExists(atPath: enginePath) else { return fatalProblem() }

        let start = colorFromHex("#232c4a") ?? NSColor.windowBackgroundColor
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1040, height: 680),
                          styleMask: [.titled, .closable, .miniaturizable, .resizable],
                          backing: .buffered, defer: false)
        window.title = "SafeSweep"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.appearance = NSAppearance(named: .darkAqua)
        window.backgroundColor = start
        window.contentMinSize = NSSize(width: 900, height: 600)
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.center()
        window.setFrameAutosaveName("SafeSweepMainWindow")

        let config = WKWebViewConfiguration()
        let content = WKUserContentController()
        content.addScriptMessageHandler(self, contentWorld: .page, name: "ss")
        config.userContentController = content
        config.websiteDataStore = WKWebsiteDataStore.nonPersistent()

        webView = WKWebView(frame: NSRect(x: 0, y: 0, width: 1040, height: 680), configuration: config)
        webView.navigationDelegate = self
        webView.allowsBackForwardNavigationGestures = false
        webView.allowsMagnification = false
        webView.unregisterDraggedTypes()   // dropping a file on the window does nothing
        if webView.responds(to: NSSelectorFromString("setDrawsBackground:")) {
            webView.setValue(false, forKey: "drawsBackground")   // no white flash while the page loads
        }
        window.contentView = webView
        webView.loadFileURL(page, allowingReadAccessTo: uiFolder)

        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func fatalProblem() {
        let a = NSAlert()
        a.messageText = "SafeSweep is incomplete"
        a.informativeText = "Some of its files are missing from the app. Please download SafeSweep again. Nothing was changed."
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
        a.messageText = "SafeSweep is still working"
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

    // MARK: Menus (About, Hide, Quit, Copy and Paste, Window)

    func buildMenus() {
        let main = NSMenu()

        let appItem = NSMenuItem()
        main.addItem(appItem)
        let appMenu = NSMenu(title: "SafeSweep")
        appMenu.addItem(withTitle: "About SafeSweep", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(withTitle: "Hide SafeSweep", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        let others = appMenu.addItem(withTitle: "Hide Others", action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h")
        others.keyEquivalentModifierMask = [.command, .option]
        appMenu.addItem(withTitle: "Show All", action: #selector(NSApplication.unhideAllApplications(_:)), keyEquivalent: "")
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(withTitle: "Quit SafeSweep", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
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

    // MARK: The page stays inside the app

    /// True for the files of SafeSweep's own window (inside the app's "ui" folder).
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

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        webView.reload()   // if the page's helper process crashes, show the page again
    }

    // MARK: Messages from the page

    func userContentController(_ userContentController: WKUserContentController,
                               didReceive message: WKScriptMessage,
                               replyHandler: @escaping (Any?, String?) -> Void) {
        // Only our own page (a file inside the app) may ask for anything.
        guard message.frameInfo.isMainFrame, isOurPage(webView.url),
              let body = message.body as? [String: Any] else {
            return replyHandler(nil, "SafeSweep refused this request.")
        }

        if let hex = body["tint"] as? String {
            if let c = colorFromHex(hex) { window.backgroundColor = c }
            return replyHandler(nil, nil)
        }

        if let path = body["icon"] as? String {
            return replyHandler(appIconDataURL(path), nil)
        }

        guard let list = body["args"] as? [Any], !list.isEmpty, list.count <= 64,
              let args = list as? [String],
              args.allSatisfy({ $0.utf8.count <= 4096 && !$0.contains("\u{0}") }),
              allowedRequests.contains(args[0]) else {
            return replyHandler(nil, "SafeSweep refused this request.")
        }
        runEngine(args, replyHandler: replyHandler)
    }

    /// Runs:  /bin/bash <app>/Contents/Resources/safesweep api <args...>
    /// The script prints exactly one line of JSON; the page reads it.
    func runEngine(_ args: [String], replyHandler: @escaping (Any?, String?) -> Void) {
        let fm = FileManager.default
        let id = UUID().uuidString
        let outURL = fm.temporaryDirectory.appendingPathComponent("safesweep-app-\(id).out")
        let errURL = fm.temporaryDirectory.appendingPathComponent("safesweep-app-\(id).err")
        let cleanup: () -> Void = {
            _ = try? fm.removeItem(at: outURL)   // only these two small files, made just above
            _ = try? fm.removeItem(at: errURL)
        }
        guard fm.createFile(atPath: outURL.path, contents: nil, attributes: [.posixPermissions: 0o600]),
              fm.createFile(atPath: errURL.path, contents: nil, attributes: [.posixPermissions: 0o600]),
              let outHandle = try? FileHandle(forWritingTo: outURL),
              let errHandle = try? FileHandle(forWritingTo: errURL) else {
            cleanup()
            let answer: [String: Any] = ["code": 1, "out": failureAnswer("SafeSweep could not make its small work files. Nothing was changed."), "err": ""]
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
            let answer: [String: Any] = ["code": 127, "out": failureAnswer("SafeSweep could not start its engine. Nothing was changed."), "err": "\(error)"]
            replyHandler(answer, nil)
        }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
