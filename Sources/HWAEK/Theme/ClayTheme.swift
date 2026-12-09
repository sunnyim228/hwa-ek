import SwiftUI
import AppKit

enum ClayColors {
    // Pure Apple Liquid-Glass Adaptive Palette (Ultra-blur translucent glass, zero rigid boxes!)
    static let claySurface = Color.white.opacity(0.18)
    static let clayWell = Color(nsColor: .labelColor).opacity(0.06)
    static let clayCard = Color(nsColor: .windowBackgroundColor).opacity(0.32)
    static let clayShadow = Color.black

    static let bubblegumPink = Color(red: 1.00, green: 0.35, blue: 0.56)     // #FF598F Strawberry gum
    static let bubblegumViolet = Color(red: 0.62, green: 0.44, blue: 0.92)   // #9E70EB Soft pastel violet
    static let mysticIndigo = Color(red: 0.16, green: 0.14, blue: 0.22)
    static let opalCyan = Color(red: 0.16, green: 0.60, blue: 0.94)          // #2999F0 Apple sky
    static let peachGlow = Color(red: 1.00, green: 0.53, blue: 0.43)         // #FF876E Warm coral-peach
    static let sunGold = Color(red: 0.88, green: 0.54, blue: 0.08)           // #E08A14 Warm amber
    static let mintGlass = Color(red: 0.14, green: 0.70, blue: 0.52)         // #24B385 Fresh mint
    static let coralAlert = Color(red: 0.94, green: 0.28, blue: 0.42)        // #F0476B Clean rose

    static let textPrimary = Color(nsColor: .labelColor)
    static let textSecondary = Color(nsColor: .secondaryLabelColor)
    static let hairline = Color.clear // Zero compartment divider lines!
}

enum ClayAssets {
    static func image(named name: String) -> NSImage? {
        #if SWIFT_PACKAGE
        if let url = Bundle.module.url(forResource: name, withExtension: "png"),
           let img = NSImage(contentsOf: url) {
            return img
        }
        #endif
        if let url = Bundle.main.url(forResource: name, withExtension: "png"),
           let img = NSImage(contentsOf: url) {
            return img
        }
        if let resURL = Bundle.main.resourceURL {
            let direct = resURL.appendingPathComponent("\(name).png")
            if let img = NSImage(contentsOf: direct) { return img }
            let nested = resURL.appendingPathComponent("HWAEK_HWAEK.bundle/\(name).png")
            if let img = NSImage(contentsOf: nested) { return img }
        }
        return nil
    }
}

/// Airy Milky-Satin Apple Frosted Glass (`NSVisualEffectView` with `.popover` frost)
struct AppleFrostedBlur: NSViewRepresentable {
    var cornerRadius: CGFloat = 30
    var material: NSVisualEffectView.Material = .popover

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = .behindWindow
        view.state = .active
        view.wantsLayer = true
        view.layer?.cornerRadius = cornerRadius
        view.layer?.masksToBounds = true
        view.alphaValue = 1.0
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.layer?.cornerRadius = cornerRadius
    }
}

/// Allows dragging 햇님이 to move the floating panel anywhere on screen, while quick tap pokes 햇님이!
struct NativeBotMoveOrPokeSurface: NSViewRepresentable {
    var onPoke: () -> Void

    final class BotInteractionView: NSView {
        var onPoke: (() -> Void)?
        private var downPoint: NSPoint = .zero
        private var didStartMove = false

        override var mouseDownCanMoveWindow: Bool { false }
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

        override func mouseDown(with event: NSEvent) {
            downPoint = NSEvent.mouseLocation
            didStartMove = false
        }

        override func mouseDragged(with event: NSEvent) {
            guard !didStartMove else { return }
            let cur = NSEvent.mouseLocation
            if hypot(cur.x - downPoint.x, cur.y - downPoint.y) > 5.0 {
                didStartMove = true
                window?.performDrag(with: event)
            }
        }

        override func mouseUp(with event: NSEvent) {
            if !didStartMove {
                onPoke?()
            }
        }
    }

    func makeNSView(context: Context) -> BotInteractionView {
        let v = BotInteractionView()
        v.onPoke = onPoke
        return v
    }

    func updateNSView(_ nsView: BotInteractionView, context: Context) {
        nsView.onPoke = onPoke
    }
}

struct WindowDragBlocker: NSViewRepresentable {
    final class BlockerView: NSView {
        override var mouseDownCanMoveWindow: Bool { false }
    }
    func makeNSView(context: Context) -> BlockerView { BlockerView() }
    func updateNSView(_ nsView: BlockerView, context: Context) {}
}

/// Airy Milky-Satin Apple Frosted Glass (~74% milky frost: crisp text readability over dense pages,
/// while keeping luminous liquid-glass glow and wallpaper depth!)
struct ClaySheetModifier: ViewModifier {
    var cornerRadius: CGFloat = 30

    func body(content: Content) -> some View {
        content
            .background(
                ZStack {
                    AppleFrostedBlur(cornerRadius: cornerRadius, material: .popover)
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(Color(nsColor: .windowBackgroundColor).opacity(0.54))
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.36),
                                    Color.white.opacity(0.08)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.52), lineWidth: 0.75)
                }
                .shadow(color: Color.black.opacity(0.14), radius: 24, x: 0, y: 10)
            )
    }
}

struct BubblegumClayButtonStyle: ButtonStyle {
    var isEmphasized: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(isEmphasized ? Color.white : ClayColors.textPrimary)
            .background(
                Capsule(style: .continuous)
                    .fill(
                        isEmphasized
                            ? LinearGradient(
                                colors: [ClayColors.bubblegumPink, ClayColors.peachGlow],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                            : LinearGradient(
                                colors: [ClayColors.clayWell, ClayColors.clayWell],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                    )
                    .shadow(
                        color: isEmphasized ? ClayColors.bubblegumPink.opacity(configuration.isPressed ? 0.14 : 0.28) : Color.clear,
                        radius: configuration.isPressed ? 3 : 8,
                        x: 0,
                        y: configuration.isPressed ? 1 : 4
                    )
            )
            .scaleEffect(configuration.isPressed ? 0.94 : 1.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.60), value: configuration.isPressed)
    }
}

extension View {
    func claySheet(cornerRadius: CGFloat = 30) -> some View {
        modifier(ClaySheetModifier(cornerRadius: cornerRadius))
    }
}
