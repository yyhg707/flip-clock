import Cocoa

/// 不抢前台的浮动面板:点它时不会把全屏的应用切走,所以能浮在全屏 Comate 等应用上面。
final class FloatingPanel: NSPanel {
    override var canBecomeKey: Bool { true }

    // 应用不在前台时菜单快捷键不生效,这里自己处理 ⌘W / ⌘M / ⌘Q
    override func sendEvent(_ event: NSEvent) {
        if event.type == .keyDown,
           event.modifierFlags.intersection(.deviceIndependentFlagsMask).contains(.command),
           let key = event.charactersIgnoringModifiers?.lowercased() {
            switch key {
            case "w": orderOut(nil); return
            case "m": miniaturize(nil); return
            case "q": NSApp.terminate(nil); return
            default: break
            }
        }
        super.sendEvent(event)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private var panel: FloatingPanel!
    private var statusItem: NSStatusItem!
    private var fullItem: NSMenuItem!
    private var topItem: NSMenuItem!

    /// 窗口模式下的行为:浮在所有窗口上方 + 跟随桌面切换;同时允许进原生全屏
    private let floatingBehavior: NSWindow.CollectionBehavior = [.canJoinAllSpaces, .fullScreenPrimary]

    func applicationDidFinishLaunching(_ notification: Notification) {
        let view = FlipClockView(frame: NSRect(x: 0, y: 0, width: 560, height: 240))
        view.onToggleFull = { [weak self] in self?.toggleFull() }
        view.onExitFull = { [weak self] in self?.exitFull() }

        panel = FloatingPanel(contentRect: view.frame,
                              styleMask: [.titled, .closable, .miniaturizable, .resizable,
                                          .nonactivatingPanel, .fullSizeContentView],
                              backing: .buffered, defer: false)
        panel.title = "翻页时钟"
        panel.titlebarAppearsTransparent = true
        panel.titleVisibility = .hidden
        panel.isMovableByWindowBackground = true
        panel.backgroundColor = .black
        panel.level = .floating                                  // 始终浮在其他窗口上方
        panel.collectionBehavior = floatingBehavior
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.delegate = self
        panel.contentView = view
        if !panel.setFrameUsingName("FlipClockWindow") { placeTopRight() }
        panel.setFrameAutosaveName("FlipClockWindow")            // 记住上次的位置和大小

        buildStatusItem()
        showPanel()
        if CommandLine.arguments.contains("--selftest") { runSelfTest() }
    }
    // 菜单栏图标:窗口关掉或最小化后从这里叫回来
    private func buildStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.title = "钟"
        let menu = NSMenu()
        menu.addItem(withTitle: "显示时钟", action: #selector(showPanel), keyEquivalent: "").target = self

        fullItem = NSMenuItem(title: "全屏", action: #selector(toggleFull), keyEquivalent: "")
        fullItem.target = self
        menu.addItem(fullItem)

        topItem = NSMenuItem(title: "始终置顶", action: #selector(toggleTop), keyEquivalent: "")
        topItem.target = self
        topItem.state = .on
        menu.addItem(topItem)

        menu.addItem(.separator())
        menu.addItem(withTitle: "退出翻页时钟",
                     action: #selector(NSApplication.terminate(_:)), keyEquivalent: "")
        statusItem.menu = menu
    }

    private func placeTopRight() {
        guard let screen = NSScreen.main else { return panel.center() }
        let v = screen.visibleFrame
        let size = panel.frame.size
        panel.setFrameOrigin(NSPoint(x: v.maxX - size.width - 24, y: v.maxY - size.height - 24))
    }

    // 再次双击 App 时也把窗口叫回来
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showPanel()
        return true
    }

    @objc private func showPanel() {
        if panel.isMiniaturized { panel.deminiaturize(nil) }
        panel.makeKeyAndOrderFront(nil)
    }

    /// 原生全屏(独立 Space、菜单栏自动隐藏),就是最早那种全屏。
    /// 进全屏前要先摘掉 .canJoinAllSpaces —— "出现在所有桌面"和"自己占一个 Space"互斥,
    /// 不摘的话 toggleFullScreen 会被系统忽略。退出后在 windowDidExitFullScreen 里加回来。
    @objc private func toggleFull() {
        if panel.styleMask.contains(.fullScreen) {
            panel.toggleFullScreen(nil)
        } else {
            panel.collectionBehavior = [.fullScreenPrimary]
            NSApp.activate(ignoringOtherApps: true)
            panel.makeKeyAndOrderFront(nil)
            panel.toggleFullScreen(nil)
        }
    }

    private func exitFull() {
        if panel.styleMask.contains(.fullScreen) { panel.toggleFullScreen(nil) }
    }

    func windowDidEnterFullScreen(_ notification: Notification) {
        fullItem.title = "退出全屏"
        panel.makeFirstResponder(panel.contentView)   // 让 Esc / f / s 还能收到
    }

    func windowDidExitFullScreen(_ notification: Notification) {
        fullItem.title = "全屏"
        panel.collectionBehavior = floatingBehavior
    }

    @objc private func toggleTop() {
        let isTop = panel.level == .floating
        panel.level = isTop ? .normal : .floating
        topItem.state = isTop ? .off : .on
    }

    /// 开发自检:启动后自动进一次全屏,打印窗口尺寸与是否真的进了全屏,然后退出
    private func runSelfTest() {
        let screen = (panel.screen ?? NSScreen.main)?.frame ?? .zero
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { self.toggleFull() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) {
            let full = self.panel.styleMask.contains(.fullScreen)
            print("fullScreen=\(full) panel=\(self.panel.frame) screen=\(screen)")
            self.exitFull()
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) { exit(full ? 0 : 1) }
        }
    }
}
/// 自检用:把翻页过程的几帧渲染成 PNG,不开窗口
/// 用法: FlipClock --render <目录> [旧两位 新两位]
func renderFrames(to dir: String, previous: [String], current: [String]) {
    let rect = NSRect(x: 0, y: 0, width: 1200, height: 460)
    for p in [0.0, 0.25, 0.49, 0.62, 0.85, 1.0] as [CGFloat] {
        let view = FlipClockView(frame: rect)
        view.debugFreeze(previous: previous, current: current, progress: p)
        guard let rep = view.bitmapImageRepForCachingDisplay(in: rect) else { continue }
        view.cacheDisplay(in: rect, to: rep)
        guard let png = rep.representation(using: .png, properties: [:]) else { continue }
        let path = "\(dir)/flip-\(Int(p * 100)).png"
        try? png.write(to: URL(fileURLWithPath: path))
        print(path)
    }
}

let app = NSApplication.shared
let args = CommandLine.arguments
if args.count >= 3, args[1] == "--render" {
    let pair = args.count >= 5 ? (args[3], args[4]) : ("09", "10")
    renderFrames(to: args[2],
                 previous: [pair.0, "59", "58"],
                 current: [pair.1, "00", "59"])
    exit(0)
}

let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)   // 不占 Dock,才能出现在别的应用的全屏空间里
app.run()
