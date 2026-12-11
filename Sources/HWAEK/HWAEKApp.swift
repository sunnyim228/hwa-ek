import AppKit
import SwiftUI

/// Borderless, transparent, draggable floating panel so HWAEK floats directly over
/// your desktop wallpaper like a compact 3D/4D companion bot — NOT a square box!
final class FloatingBotPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
    var onArrowKey: ((Bool) -> Void)? // true = right (keep), false = left (discard)
    var onEscapeKey: (() -> Void)?

    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 123: onArrowKey?(false) // Left Arrow -> Discard
        case 124: onArrowKey?(true)  // Right Arrow -> Keep
        case 53:  onEscapeKey?()     // Esc -> Collapse
        default: super.keyDown(with: event)
        }
    }

    init(contentView: NSView) {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 284, height: 176),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        self.isOpaque = false
        self.backgroundColor = .clear
        self.hasShadow = false
        self.level = .floating
        self.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        // CRITICAL: Keep false so AppKit NEVER hijacks our stretchy bubblegum & card drags!
        // Dragging 햇님이 itself moves the window via `performDrag(with:)`.
        self.isMovableByWindowBackground = false
        self.hidesOnDeactivate = false
        self.contentView = contentView
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var panel: FloatingBotPanel!
    private var hostingView: NSHostingView<FloatingBotView>!
    private var viewModel: HwaekViewModel!
    private var globalClickMonitor: Any?
    private var hasUserDraggedPanel = false
    private var isProgrammaticMove = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        viewModel = HwaekViewModel()
        viewModel.onDismissRequested = { [weak self] in
            self?.hideBot()
        }
        viewModel.onLayoutChange = { [weak self] in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) {
                self?.resizePanelKeepingTopCenterAnchored()
            }
        }
        viewModel.onNeedsAttentionChanged = { [weak self] needsAttention in
            self?.updateStatusItemBadge(needsAttention: needsAttention)
        }

        setupStatusItem()
        setupFloatingPanel()

        let isMorningLaunch = CommandLine.arguments.contains("--morning")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { [weak self] in
            self?.showBot(anchorToStatusItem: true)
            if isMorningLaunch {
                self?.viewModel.refreshAll(isMorningWake: true)
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        if let monitor = globalClickMonitor {
            NSEvent.removeMonitor(monitor)
        }
    }

    private func setupStatusItem() {
        // Icon-only crisp native template menu bar icon (Stretched Bubblegum + Sun Glasses fusion!)
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        guard let button = statusItem.button else { return }

        button.image = renderMenuBarIcon(needsAttention: false)
        button.title = ""
        button.toolTip = "hwa-EK! (홱)"
        button.target = self
        button.action = #selector(toggleBot)
    }

    private func updateStatusItemBadge(needsAttention: Bool) {
        guard let button = statusItem.button else { return }
        button.image = renderMenuBarIcon(needsAttention: needsAttention)
    }

    /// Logo 4 sculpted into 햇님이: stretchy bubblegum drop on left pulling into scalloped sun-face
    /// with crisp hollow round glasses (Retina monochrome template icon for Dark & Light menu bars!)
    private func renderMenuBarIcon(needsAttention: Bool) -> NSImage {
        let size = NSSize(width: 28, height: 19)
        let img = NSImage(size: size, flipped: false) { _ in
            NSColor.black.setFill()

            let cy: CGFloat = 9.5
            let cxSun: CGFloat = 18.6

            // 1. Unified stretchy bubblegum droplet (left) + scalloped 햇님이 sun-head (right)
            let shape = NSBezierPath()
            shape.windingRule = .evenOdd

            // Left gum anchor & pinched stretching waist into sun's top-left
            let leftTipX: CGFloat = 2.2
            let anchorX: CGFloat = 4.5
            let anchorR: CGFloat = 2.45
            let waistX: CGFloat = 9.4
            let waistHalf: CGFloat = 1.55

            let startAngle: CGFloat = 135.0 * .pi / 180.0   // top-left of sun
            let endAngle: CGFloat = -135.0 * .pi / 180.0    // bottom-left of sun
            let innerR: CGFloat = 5.95
            let petalR: CGFloat = 8.25

            let topJoin = NSPoint(x: cxSun + cos(startAngle) * innerR, y: cy + sin(startAngle) * innerR)
            let botJoin = NSPoint(x: cxSun + cos(endAngle) * innerR, y: cy + sin(endAngle) * innerR)

            shape.move(to: NSPoint(x: anchorX, y: cy + anchorR))
            shape.curve(
                to: NSPoint(x: waistX, y: cy + waistHalf),
                controlPoint1: NSPoint(x: anchorX + 2.2, y: cy + anchorR),
                controlPoint2: NSPoint(x: waistX - 1.8, y: cy + waistHalf)
            )
            shape.curve(
                to: topJoin,
                controlPoint1: NSPoint(x: waistX + 2.0, y: cy + waistHalf),
                controlPoint2: NSPoint(x: topJoin.x - 1.4, y: topJoin.y - 0.6)
            )

            // 6 soft scalloped 햇님이 sun petals sweeping clockwise around top -> right -> bottom!
            let petalCount = 6
            let totalSweep: CGFloat = -(270.0 * .pi / 180.0)
            let step = totalSweep / CGFloat(petalCount)
            for i in 0..<petalCount {
                let a0 = startAngle + CGFloat(i) * step
                let aMid = a0 + step * 0.5
                let a1 = a0 + step
                let p0 = NSPoint(x: cxSun + cos(a0) * innerR, y: cy + sin(a0) * innerR)
                let p1 = NSPoint(x: cxSun + cos(a1) * innerR, y: cy + sin(a1) * innerR)
                let ctrl = NSPoint(x: cxSun + cos(aMid) * petalR, y: cy + sin(aMid) * petalR)
                shape.curve(
                    to: p1,
                    controlPoint1: NSPoint(x: (p0.x + ctrl.x * 2) / 3, y: (p0.y + ctrl.y * 2) / 3),
                    controlPoint2: NSPoint(x: (p1.x + ctrl.x * 2) / 3, y: (p1.y + ctrl.y * 2) / 3)
                )
            }

            // Bottom waist sweeping back into left gum droplet
            shape.curve(
                to: NSPoint(x: waistX, y: cy - waistHalf),
                controlPoint1: NSPoint(x: botJoin.x - 1.4, y: botJoin.y + 0.6),
                controlPoint2: NSPoint(x: waistX + 2.0, y: cy - waistHalf)
            )
            shape.curve(
                to: NSPoint(x: anchorX, y: cy - anchorR),
                controlPoint1: NSPoint(x: waistX - 1.8, y: cy - waistHalf),
                controlPoint2: NSPoint(x: anchorX + 2.2, y: cy - anchorR)
            )

            // Rounded left droplet cap
            let k: CGFloat = 0.55228 * anchorR
            shape.curve(
                to: NSPoint(x: leftTipX, y: cy),
                controlPoint1: NSPoint(x: anchorX - k, y: cy - anchorR),
                controlPoint2: NSPoint(x: leftTipX, y: cy - k)
            )
            shape.curve(
                to: NSPoint(x: anchorX, y: cy + anchorR),
                controlPoint1: NSPoint(x: leftTipX, y: cy + k),
                controlPoint2: NSPoint(x: anchorX - k, y: cy + anchorR)
            )
            shape.close()

            // 2. Signature hollow round glasses cut right out of 햇님이's face!
            let lx: CGFloat = cxSun - 2.35
            let rx: CGFloat = cxSun + 2.35
            let eyeY: CGFloat = cy + 0.25
            let lensR: CGFloat = 1.95
            shape.appendOval(in: NSRect(x: lx - lensR, y: eyeY - lensR, width: lensR * 2, height: lensR * 2))
            shape.appendOval(in: NSRect(x: rx - lensR, y: eyeY - lensR, width: lensR * 2, height: lensR * 2))

            shape.fill()

            // 3. Cute expressive pupils inside glasses when clutter is waiting!
            if needsAttention {
                let d: CGFloat = 0.85
                NSBezierPath(ovalIn: NSRect(x: lx - d, y: eyeY - d, width: d * 2, height: d * 2)).fill()
                NSBezierPath(ovalIn: NSRect(x: rx - d, y: eyeY - d, width: d * 2, height: d * 2)).fill()
            }

            return true
        }
        img.isTemplate = true
        return img
    }

    private func setupFloatingPanel() {
        let rootView = FloatingBotView(vm: viewModel)
        hostingView = NSHostingView(rootView: rootView)
        hostingView.wantsLayer = true
        hostingView.layer?.backgroundColor = NSColor.clear.cgColor

        panel = FloatingBotPanel(contentView: hostingView)
        panel.onArrowKey = { [weak self] isRight in
            Task { @MainActor in
                guard let self, self.viewModel.isDrawerOpen, !self.viewModel.showSettings,
                      self.viewModel.activeTab != .apps else { return }
                if let topItem = self.viewModel.deckItems(for: self.viewModel.activeTab).first {
                    if isRight { self.viewModel.swipeKeepCard(topItem) }
                    else { self.viewModel.swipeDiscardCard(topItem) }
                }
            }
        }
        panel.onEscapeKey = { [weak self] in
            Task { @MainActor in
                self?.viewModel.collapseDrawer()
            }
        }

        NotificationCenter.default.addObserver(
            forName: NSWindow.didMoveNotification,
            object: panel,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                if self?.panel.isVisible == true && self?.isProgrammaticMove == false {
                    self?.hasUserDraggedPanel = true
                }
            }
        }
    }

    @objc private func toggleBot() {
        if panel.isVisible {
            hideBot()
        } else {
            viewModel.randomizeGreetingPose()
            viewModel.refreshAll()
            // Re-anchor snugly right under the menu bar icon unless pinned elsewhere
            if !viewModel.isPinned {
                hasUserDraggedPanel = false
            }
            showBot(anchorToStatusItem: !hasUserDraggedPanel)
        }
    }

    private func showBot(anchorToStatusItem: Bool) {
        hostingView.layoutSubtreeIfNeeded()
        let fitting = hostingView.fittingSize
        let width = max(284, fitting.width)
        let height = max(168, fitting.height)

        var origin: NSPoint
        if anchorToStatusItem, let button = statusItem.button, let btnWin = button.window {
            let btnFrame = btnWin.frame
            let screen = btnWin.screen ?? NSScreen.main ?? NSScreen.screens.first!
            let visible = screen.visibleFrame
            // Anchor directly beneath the menu bar icon with a crisp 24pt gap — close & clear!
            var x = btnFrame.midX - width / 2.0
            x = min(max(visible.minX + 10, x), visible.maxX - width - 10)
            let y = visible.maxY - height - 24
            origin = NSPoint(x: x, y: y)
        } else {
            origin = panel.frame.origin
            if origin == .zero, let screen = NSScreen.main {
                let visible = screen.visibleFrame
                origin = NSPoint(x: visible.maxX - width - 20, y: visible.maxY - height - 24)
            }
        }

        isProgrammaticMove = true
        panel.setFrame(NSRect(origin: origin, size: NSSize(width: width, height: height)), display: true)
        isProgrammaticMove = false
        panel.alphaValue = 0.0
        panel.orderFrontRegardless()
        panel.makeKey()
        NSApp.activate(ignoringOtherApps: true)

        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.22
            ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().alphaValue = 1.0
        }

        installOutsideClickMonitor()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { [weak self] in
            self?.viewModel.playGumPeekTease()
        }
    }

    private func resizePanelKeepingTopCenterAnchored() {
        guard panel.isVisible else { return }
        hostingView.layoutSubtreeIfNeeded()
        let fitting = hostingView.fittingSize
        let newW = max(284, fitting.width)
        let newH = max(168, fitting.height)
        let oldFrame = panel.frame
        let topY = oldFrame.maxY
        let midX = oldFrame.midX
        let screen = (panel.screen ?? NSScreen.main)?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)

        var newX = midX - newW / 2.0
        newX = min(max(screen.minX + 10, newX), screen.maxX - newW - 10)
        let newY = max(screen.minY + 12, topY - newH)
        let newFrame = NSRect(x: newX, y: newY, width: newW, height: newH)

        isProgrammaticMove = true
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.24
            ctx.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            panel.animator().setFrame(newFrame, display: true)
        }, completionHandler: { [weak self] in
            Task { @MainActor in
                self?.isProgrammaticMove = false
            }
        })
    }

    private func hideBot() {
        if let monitor = globalClickMonitor {
            NSEvent.removeMonitor(monitor)
            globalClickMonitor = nil
        }
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.16
            panel.animator().alphaValue = 0.0
        }, completionHandler: { [weak self] in
            Task { @MainActor in
                self?.panel.orderOut(nil)
                self?.panel.alphaValue = 1.0
            }
        })
    }

    private func installOutsideClickMonitor() {
        if let monitor = globalClickMonitor {
            NSEvent.removeMonitor(monitor)
        }
        globalClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.panel.isVisible, !self.viewModel.isPinned else { return }
                let mouseLoc = NSEvent.mouseLocation
                if !self.panel.frame.contains(mouseLoc) {
                    if let btnFrame = self.statusItem.button?.window?.frame, btnFrame.contains(mouseLoc) {
                        return
                    }
                    self.hideBot()
                }
            }
        }
    }
}

@main
struct HWAEKMain {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.run()
    }
}
