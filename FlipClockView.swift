import Cocoa
import QuartzCore

/// Fliqlo 风格翻页时钟:黑底圆角卡片 + 上下两片翻页动画,时间固定取北京时间。
final class FlipClockView: NSView {

    private struct Slot {
        var current: String
        var previous: String
        var progress: CGFloat   // 1 = 静止
    }

    private static let beijing = TimeZone(identifier: "Asia/Shanghai")
        ?? TimeZone(secondsFromGMT: 8 * 3600)!

    private let bgColor = NSColor(white: 0.03, alpha: 1)
    private let cardColor = NSColor(white: 0.105, alpha: 1)
    private let digitColor = NSColor(white: 0.88, alpha: 1)
    private let flipDuration: CGFloat = 0.42

    private var slots: [Slot] = []
    private var timer: Timer?
    private var lastFrame = CACurrentMediaTime()

    var showsSeconds = true {
        didSet { slots = []; needsDisplay = true }
    }

    private lazy var dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.timeZone = Self.beijing
        f.dateFormat = "M月d日 EEEE"
        return f
    }()

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.backgroundColor = bgColor.cgColor
    }

    required init?(coder: NSCoder) { fatalError("not supported") }

    override var isOpaque: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    // MARK: - 计时

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        timer?.invalidate()
        timer = nil
        guard window != nil else { return }
        let t = Timer(timeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(t, forMode: .common)
        timer = t
        lastFrame = CACurrentMediaTime()
        tick()
    }

    private func tick() {
        let now = CACurrentMediaTime()
        let dt = CGFloat(max(0, min(0.25, now - lastFrame)))
        lastFrame = now
        var dirty = false

        let values = currentValues()
        if slots.count != values.count {
            slots = values.map { Slot(current: $0, previous: $0, progress: 1) }
            dirty = true
        } else {
            for i in values.indices where values[i] != slots[i].current {
                slots[i].previous = slots[i].current
                slots[i].current = values[i]
                slots[i].progress = 0
                dirty = true
            }
        }
        for i in slots.indices where slots[i].progress < 1 {
            slots[i].progress = min(1, slots[i].progress + dt / flipDuration)
            dirty = true
        }
        if dirty { needsDisplay = true }
    }

    private func currentValues() -> [String] {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = Self.beijing
        let c = cal.dateComponents([.hour, .minute, .second], from: Date())
        var out = [pad(c.hour), pad(c.minute)]
        if showsSeconds { out.append(pad(c.second)) }
        return out
    }

    private func pad(_ v: Int?) -> String { String(format: "%02d", v ?? 0) }
    // MARK: - 绘制

    override func draw(_ dirtyRect: NSRect) {
        bgColor.setFill()
        bounds.fill()
        guard !slots.isEmpty else { return }

        let aspect: CGFloat = 1.16     // 卡片宽/高
        let gapR: CGFloat = 0.085      // 卡片间距(按卡片高度计)
        let secScale: CGFloat = 0.5    // 秒卡片相对大小
        var ratio = aspect * 2 + gapR
        if slots.count > 2 { ratio += gapR + aspect * secScale }

        let cardH = min(bounds.height * 0.62, bounds.width * 0.92 / ratio)
        let cardW = cardH * aspect
        let gap = cardH * gapR
        var x = (bounds.width - cardH * ratio) / 2
        let y = (bounds.height - cardH) / 2 + bounds.height * 0.035

        for (i, slot) in slots.enumerated() {
            let w = i < 2 ? cardW : cardW * secScale
            let h = i < 2 ? cardH : cardH * secScale
            drawCard(NSRect(x: x, y: y, width: w, height: h), slot)
            x += w + gap
        }
        drawDateLabel(cardBottom: y, cardH: cardH)
    }

    private func drawCard(_ rect: NSRect, _ slot: Slot) {
        let radius = rect.height * 0.085
        cardColor.setFill()
        NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()

        let fs = fontSize(for: rect)
        let upper = NSRect(x: rect.minX, y: rect.midY, width: rect.width, height: rect.height / 2)
        let lower = NSRect(x: rect.minX, y: rect.minY, width: rect.width, height: rect.height / 2)

        if slot.progress >= 1 {
            drawDigits(slot.current, rect, upper, radius, fs)
            drawDigits(slot.current, rect, lower, radius, fs)
        } else {
            drawDigits(slot.current, rect, upper, radius, fs)     // 新数字的上半(被落下的旧卡片遮住)
            drawDigits(slot.previous, rect, lower, radius, fs)    // 旧数字的下半(等新卡片盖上)
            if slot.progress < 0.5 {
                let s = 1 - slot.progress * 2
                drawFlap(slot.previous, rect, upper, radius, fs, scale: s, shade: (1 - s) * 0.5)
            } else {
                let s = (slot.progress - 0.5) * 2
                drawFlap(slot.current, rect, lower, radius, fs, scale: s, shade: (1 - s) * 0.5)
            }
        }

        NSColor(white: 0, alpha: 0.55).setFill()
        NSRect(x: rect.minX, y: rect.midY - max(0.5, rect.height * 0.006),
               width: rect.width, height: max(1, rect.height * 0.012)).fill()
    }
    private func drawDigits(_ text: String, _ card: NSRect, _ clip: NSRect,
                            _ radius: CGFloat, _ fs: CGFloat) {
        NSGraphicsContext.saveGraphicsState()
        NSBezierPath(roundedRect: card, xRadius: radius, yRadius: radius).addClip()
        NSBezierPath(rect: clip).addClip()
        drawText(text, card, fs)
        NSGraphicsContext.restoreGraphicsState()
    }

    /// 翻动中的那一片:内容沿中缝做纵向压缩,外加随角度加深的阴影
    private func drawFlap(_ text: String, _ card: NSRect, _ clip: NSRect, _ radius: CGFloat,
                          _ fs: CGFloat, scale: CGFloat, shade: CGFloat) {
        NSGraphicsContext.saveGraphicsState()
        NSBezierPath(roundedRect: card, xRadius: radius, yRadius: radius).addClip()
        NSBezierPath(rect: clip).addClip()

        let t = NSAffineTransform()
        t.translateX(by: 0, yBy: card.midY)
        t.scaleX(by: 1, yBy: max(0.0001, scale))
        t.translateX(by: 0, yBy: -card.midY)
        t.concat()

        cardColor.setFill()
        NSBezierPath(roundedRect: card, xRadius: radius, yRadius: radius).fill()
        drawText(text, card, fs)
        NSColor(white: 0, alpha: shade).setFill()
        clip.fill()
        NSGraphicsContext.restoreGraphicsState()
    }

    private func drawText(_ text: String, _ card: NSRect, _ fs: CGFloat) {
        let font = NSFont.monospacedDigitSystemFont(ofSize: fs, weight: .medium)
        let attr = NSAttributedString(string: text,
                                      attributes: [.font: font, .foregroundColor: digitColor])
        let size = attr.size()
        attr.draw(at: NSPoint(x: card.midX - size.width / 2,
                              y: card.midY - font.capHeight / 2 + font.descender))
    }

    private func fontSize(for card: NSRect) -> CGFloat {
        var fs = card.height * 0.80
        let probe = NSAttributedString(
            string: "00",
            attributes: [.font: NSFont.monospacedDigitSystemFont(ofSize: fs, weight: .medium)])
        let maxW = card.width * 0.84
        let w = probe.size().width
        if w > maxW { fs *= maxW / w }
        return fs
    }
    private func drawDateLabel(cardBottom: CGFloat, cardH: CGFloat) {
        let fs = max(10, cardH * 0.095)
        let s = NSAttributedString(
            string: dateFormatter.string(from: Date()) + "   北京时间",
            attributes: [.font: NSFont.systemFont(ofSize: fs, weight: .regular),
                         .foregroundColor: NSColor(white: 0.42, alpha: 1)])
        let size = s.size()
        s.draw(at: NSPoint(x: (bounds.width - size.width) / 2,
                           y: cardBottom - cardH * 0.11 - size.height))
    }

    // MARK: - 交互

    /// 由 AppDelegate 注入:f 键 / 双击切换全屏
    var onToggleFull: (() -> Void)?
    /// Esc 退出全屏
    var onExitFull: (() -> Void)?

    override func keyDown(with event: NSEvent) {
        switch event.charactersIgnoringModifiers?.lowercased() {
        case "\u{1b}":
            onExitFull?()
        case "f":
            onToggleFull?()
        case "s":
            showsSeconds.toggle()
        default:
            super.keyDown(with: event)
        }
    }

    override func mouseDown(with event: NSEvent) {
        if event.clickCount == 2 {
            onToggleFull?()
        } else {
            super.mouseDown(with: event)                 // 交给窗口拖动
        }
    }

    /// 仅供 `--render` 自检:按指定进度冻结一帧
    func debugFreeze(previous: [String], current: [String], progress: CGFloat) {
        timer?.invalidate()
        timer = nil
        slots = zip(previous, current).map { Slot(current: $1, previous: $0, progress: progress) }
        needsDisplay = true
    }
}
