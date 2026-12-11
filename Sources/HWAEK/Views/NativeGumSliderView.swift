import SwiftUI
import AppKit
import QuartzCore

enum GumActionDirection: CaseIterable, Equatable {
    case desktopTidy // Upper-Right arc: 1-sec Desktop folder tidy (Mint-Sky)
    case allClean    // Mid-Right arc: All-in-one safe clean (Strawberry-Pink)
    case appSpeed    // Lower-Right arc: Heavy background app speed boost (Violet-Amber)

    var gradientColors: [CGColor] {
        switch self {
        case .desktopTidy:
            return [
                NSColor(red: 0.04, green: 0.68, blue: 0.94, alpha: 1.0).cgColor,
                NSColor(red: 0.05, green: 0.76, blue: 0.56, alpha: 1.0).cgColor
            ]
        case .allClean:
            return [
                NSColor(red: 1.00, green: 0.28, blue: 0.56, alpha: 1.0).cgColor,
                NSColor(red: 1.00, green: 0.52, blue: 0.38, alpha: 1.0).cgColor
            ]
        case .appSpeed:
            return [
                NSColor(red: 0.54, green: 0.35, blue: 1.00, alpha: 1.0).cgColor,
                NSColor(red: 1.00, green: 0.60, blue: 0.26, alpha: 1.0).cgColor
            ]
        }
    }

    var primaryNSColor: NSColor {
        switch self {
        case .desktopTidy: return NSColor(red: 0.10, green: 0.80, blue: 0.72, alpha: 1.0)
        case .allClean: return NSColor(red: 1.00, green: 0.32, blue: 0.56, alpha: 1.0)
        case .appSpeed: return NSColor(red: 0.58, green: 0.38, blue: 0.98, alpha: 1.0)
        }
    }

    var sparkleNSColor: NSColor {
        switch self {
        case .desktopTidy: return NSColor(red: 0.56, green: 0.98, blue: 0.92, alpha: 1.0)
        case .allClean: return NSColor(red: 1.00, green: 0.84, blue: 0.91, alpha: 1.0)
        case .appSpeed: return NSColor(red: 0.88, green: 0.78, blue: 1.00, alpha: 1.0)
        }
    }

    /// Symmetrical 120° Y-Clock radiating around centered 햇님이 — ALL 3 pills sit 100% BELOW the menu bar!
    /// 10시 (↖ Desktop Tidy) · 6시 (↓ Quick Clean) · 2시 (↗ Speed Up)
    var fanAngleRadians: CGFloat {
        switch self {
        case .desktopTidy: return -158.0 * .pi / 180.0 // 10시 (upper-left, well below menu bar!)
        case .allClean:    return   90.0 * .pi / 180.0 // 6시 (straight DOWN — long juicy pull!)
        case .appSpeed:    return  -22.0 * .pi / 180.0 // 2시 (upper-right, symmetric twin!)
        }
    }

    var fanDistance: CGFloat {
        switch self {
        case .desktopTidy: return 156.0
        case .allClean:    return 168.0
        case .appSpeed:    return 156.0
        }
    }

    /// Tiny resting pearl angles around 햇님이's halo (10시 · 2시 · 6시)
    var restingPearlAngleRadians: CGFloat {
        switch self {
        case .desktopTidy: return -150.0 * .pi / 180.0 // 10시
        case .allClean:    return   90.0 * .pi / 180.0 // 6시 (tucked neatly below pill)
        case .appSpeed:    return  -30.0 * .pi / 180.0 // 2시
        }
    }

    func fanOffset(scale: CGFloat = 1.0) -> CGPoint {
        let d = fanDistance * scale
        return CGPoint(x: cos(fanAngleRadians) * d, y: sin(fanAngleRadians) * d)
    }

    var symbolName: String {
        switch self {
        case .desktopTidy: return "folder.badge.plus"
        case .allClean: return "sparkles"
        case .appSpeed: return "bolt.fill"
        }
    }

    func pillLabel(for lang: AppLanguage) -> String {
        switch self {
        case .desktopTidy: return lang.t("바탕화면", "Desktop")
        case .allClean: return lang.t("한방 청소", "Quick Clean")
        case .appSpeed: return lang.t("느림 해결", "Speed Up")
        }
    }

    func pullingHint(for lang: AppLanguage) -> String {
        switch self {
        case .desktopTidy: return lang.t("바탕화면 형식별 자동 폴더링!", "Auto-Sort Desktop by Type!")
        case .allClean: return lang.t("찌꺼기 한 번에 홱! 청소!", "All-in-One Quick Clean!")
        case .appSpeed: return lang.t("무겁게 켜진 앱 정리!", "Close Heavy Apps!")
        }
    }
}

// MARK: - Shared 360° Organic Curving Glossy Bubblegum Path Builder

private func makeFreeformGumPaths(
    from anchor: CGPoint,
    to head: CGPoint,
    whip: CGPoint,
    tension: CGFloat
) -> (body: CGPath, sheen: CGPath, unit: CGPoint)? {
    let dx = head.x - anchor.x
    let dy = head.y - anchor.y
    let dist = hypot(dx, dy)
    guard dist > 3.0 else { return nil }

    let ux = dx / dist
    let uy = dy / dist
    // Perpendicular normal
    let nx = -uy
    let ny = ux

    // Subtle organic gravity sag + dynamic elastic whip lag so the gum curves fluidly in 2D!
    let sagY = 7.5 * tension * abs(ux)
    let mid = CGPoint(
        x: (anchor.x + head.x) * 0.5 + whip.x,
        y: (anchor.y + head.y) * 0.5 + whip.y + sagY
    )

    // Smooth midpoint normal aligned to the curved path
    let m1x = mid.x - anchor.x
    let m1y = mid.y - anchor.y
    let m2x = head.x - mid.x
    let m2y = head.y - mid.y
    let l1 = max(1.0, hypot(m1x, m1y))
    let l2 = max(1.0, hypot(m2x, m2y))
    var tmx = (m1x / l1 + m2x / l2)
    var tmy = (m1y / l1 + m2y / l2)
    let tml = max(0.001, hypot(tmx, tmy))
    tmx /= tml
    tmy /= tml
    let nmx = -tmy
    let nmy = tmx

    // Thick, juicy concave bubblegum silhouette that stays plump & glossy even across 300pt+ stretches!
    let baseR: CGFloat = 23.0
    let leftR: CGFloat = max(10.5, baseR - tension * 7.0)
    let rightR: CGFloat = max(15.0, baseR - tension * 2.5)
    let neck: CGFloat = max(4.8, 18.5 * (1.0 - tension * 0.72))

    let aTop = CGPoint(x: anchor.x + nx * leftR, y: anchor.y + ny * leftR)
    let aBot = CGPoint(x: anchor.x - nx * leftR, y: anchor.y - ny * leftR)
    let mTop = CGPoint(x: mid.x + nmx * neck, y: mid.y + nmy * neck)
    let mBot = CGPoint(x: mid.x - nmx * neck, y: mid.y - nmy * neck)
    let hTop = CGPoint(x: head.x + nx * rightR, y: head.y + ny * rightR)
    let hBot = CGPoint(x: head.x - nx * rightR, y: head.y - ny * rightR)

    let h1 = l1 * 0.42
    let h1m = l1 * 0.34
    let h2m = l2 * 0.34
    let h2 = l2 * 0.42

    let body = CGMutablePath()
    body.move(to: aTop)

    // Side 1: anchor -> curved pinched waist -> head
    body.addCurve(
        to: mTop,
        control1: CGPoint(x: aTop.x + ux * h1, y: aTop.y + uy * h1),
        control2: CGPoint(x: mTop.x - tmx * h1m, y: mTop.y - tmy * h1m)
    )
    body.addCurve(
        to: hTop,
        control1: CGPoint(x: mTop.x + tmx * h2m, y: mTop.y + tmy * h2m),
        control2: CGPoint(x: hTop.x - ux * h2, y: hTop.y - uy * h2)
    )

    // Rounded cap tucked smoothly behind 햇님이
    let kr: CGFloat = 0.55228 * rightR
    let hTip = CGPoint(x: head.x + ux * rightR, y: head.y + uy * rightR)
    body.addCurve(
        to: hTip,
        control1: CGPoint(x: hTop.x + ux * kr, y: hTop.y + uy * kr),
        control2: CGPoint(x: hTip.x + nx * kr, y: hTip.y + ny * kr)
    )
    body.addCurve(
        to: hBot,
        control1: CGPoint(x: hTip.x - nx * kr, y: hTip.y - ny * kr),
        control2: CGPoint(x: hBot.x + ux * kr, y: hBot.y + uy * kr)
    )

    // Side 2: head -> curved pinched waist -> anchor
    body.addCurve(
        to: mBot,
        control1: CGPoint(x: hBot.x - ux * h2, y: hBot.y - uy * h2),
        control2: CGPoint(x: mBot.x + tmx * h2m, y: mBot.y + tmy * h2m)
    )
    body.addCurve(
        to: aBot,
        control1: CGPoint(x: mBot.x - tmx * h1m, y: mBot.y - tmy * h1m),
        control2: CGPoint(x: aBot.x + ux * h1, y: aBot.y + uy * h1)
    )

    // Rounded bubblegum droplet anchor cap facing opposite the pull vector (-u)
    let kl: CGFloat = 0.55228 * leftR
    let aTip = CGPoint(x: anchor.x - ux * leftR, y: anchor.y - uy * leftR)
    body.addCurve(
        to: aTip,
        control1: CGPoint(x: aBot.x - ux * kl, y: aBot.y - uy * kl),
        control2: CGPoint(x: aTip.x - nx * kl, y: aTip.y - ny * kl)
    )
    body.addCurve(
        to: aTop,
        control1: CGPoint(x: aTip.x + nx * kl, y: aTip.y + ny * kl),
        control2: CGPoint(x: aTop.x - ux * kl, y: aTop.y - uy * kl)
    )
    body.closeSubpath()

    // Overhead glossy candy specular highlight riding along whichever side faces upward!
    let topSign: CGFloat = (ny < 0 || (abs(ny) < 0.01 && nx < 0)) ? 1.0 : -1.0
    let sStart = CGPoint(
        x: anchor.x + ux * 3.0 + nx * topSign * leftR * 0.56,
        y: anchor.y + uy * 3.0 + ny * topSign * leftR * 0.56
    )
    let sMid = CGPoint(
        x: mid.x + nmx * topSign * (neck * 0.62 + 1.8),
        y: mid.y + nmy * topSign * (neck * 0.62 + 1.8)
    )
    let sEnd = CGPoint(
        x: head.x - ux * 10.0 + nx * topSign * rightR * 0.50,
        y: head.y - uy * 10.0 + ny * topSign * rightR * 0.50
    )
    let sheen = CGMutablePath()
    sheen.move(to: sStart)
    sheen.addQuadCurve(to: sEnd, control: sMid)

    return (body, sheen, CGPoint(x: ux, y: uy))
}

/// 120Hz Unconfined Open-Air Free-Form 2D Glossy Bubblegum Slingshot!
/// - Snug right beneath the menu bar when resting (zero wasted top gap!)
/// - Launches a click-through open-air transparent drag stage on grab so 햇님이 can stretch
///   freely, flexibly, and organically in full 2D (not trapped in a straight horizontal rail!)
struct NativeGumSliderView: NSViewRepresentable {
    let width: CGFloat
    var height: CGFloat = 152
    var language: AppLanguage = .ko
    let mascotImageName: String
    let headline: String
    let subtitle: String
    let isExpanded: Bool
    let isBusy: Bool
    let onSnapDirection: (GumActionDirection) -> Void
    let onPoke: () -> Void
    let onToggleDrawer: () -> Void

    func makeNSView(context: Context) -> SunGumSliderNSView {
        let view = SunGumSliderNSView(frame: NSRect(x: 0, y: 0, width: width, height: height))
        view.onSnapDirection = onSnapDirection
        view.onPoke = onPoke
        view.onToggleDrawer = onToggleDrawer
        view.applyState(
            width: width,
            height: height,
            language: language,
            mascotImageName: mascotImageName,
            headline: headline,
            subtitle: subtitle,
            isExpanded: isExpanded,
            isBusy: isBusy
        )
        return view
    }

    func updateNSView(_ nsView: SunGumSliderNSView, context: Context) {
        nsView.onSnapDirection = onSnapDirection
        nsView.onPoke = onPoke
        nsView.onToggleDrawer = onToggleDrawer
        nsView.applyState(
            width: width,
            height: height,
            language: language,
            mascotImageName: mascotImageName,
            headline: headline,
            subtitle: subtitle,
            isExpanded: isExpanded,
            isBusy: isBusy
        )
    }
}

/// Glossy candy pill target node rendered along the open-air curved radial fan
private final class GlossyFanPillView: NSView {
    private let bgGrad = CAGradientLayer()
    private let sheenLayer = CAGradientLayer()
    private let iconView = NSImageView(frame: .zero)
    private let labelField = NSTextField(labelWithString: "")
    let direction: GumActionDirection

    override var isFlipped: Bool { true }

    init(direction: GumActionDirection) {
        self.direction = direction
        super.init(frame: NSRect(x: 0, y: 0, width: 92, height: 28))
        wantsLayer = true
        layer?.masksToBounds = false

        let scale = NSScreen.main?.backingScaleFactor ?? 2.0

        bgGrad.colors = direction.gradientColors
        bgGrad.startPoint = CGPoint(x: 0, y: 0)
        bgGrad.endPoint = CGPoint(x: 1, y: 1)
        bgGrad.cornerRadius = 14
        bgGrad.contentsScale = scale
        bgGrad.shadowColor = direction.primaryNSColor.cgColor
        bgGrad.shadowOpacity = 0.48
        bgGrad.shadowRadius = 11
        bgGrad.shadowOffset = CGSize(width: 0, height: -3)
        bgGrad.borderColor = NSColor.white.withAlphaComponent(0.76).cgColor
        bgGrad.borderWidth = 0.9
        layer?.addSublayer(bgGrad)

        sheenLayer.colors = [
            NSColor.white.withAlphaComponent(0.60).cgColor,
            NSColor.white.withAlphaComponent(0.0).cgColor
        ]
        sheenLayer.startPoint = CGPoint(x: 0.5, y: 0)
        sheenLayer.endPoint = CGPoint(x: 0.5, y: 0.65)
        sheenLayer.cornerRadius = 13
        sheenLayer.contentsScale = scale
        layer?.addSublayer(sheenLayer)

        if let sym = NSImage(systemSymbolName: direction.symbolName, accessibilityDescription: nil) {
            let cfg = NSImage.SymbolConfiguration(pointSize: 10.0, weight: .bold)
            iconView.image = sym.withSymbolConfiguration(cfg)
        }
        iconView.contentTintColor = .white
        addSubview(iconView)

        labelField.font = NSFont.systemFont(ofSize: 11.0, weight: .heavy)
        labelField.textColor = .white
        labelField.isEditable = false
        labelField.isSelectable = false
        labelField.drawsBackground = false
        labelField.isBezeled = false
        labelField.wantsLayer = true
        labelField.layer?.shadowColor = NSColor.black.cgColor
        labelField.layer?.shadowOpacity = 0.25
        labelField.layer?.shadowRadius = 2.0
        labelField.layer?.shadowOffset = CGSize(width: 0, height: -1)
        addSubview(labelField)

        updateLanguage(.ko)
    }

    required init?(coder: NSCoder) { fatalError() }

    func updateLanguage(_ lang: AppLanguage) {
        labelField.stringValue = direction.pillLabel(for: lang)
        layoutContents()
    }

    override func layout() {
        super.layout()
        layoutContents()
    }

    private func layoutContents() {
        let w = bounds.width
        let h = bounds.height
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        bgGrad.frame = bounds
        sheenLayer.frame = CGRect(x: 2, y: 1.5, width: w - 4, height: h * 0.55)
        CATransaction.commit()

        iconView.frame = NSRect(x: 10, y: (h - 13) * 0.5, width: 13, height: 13)
        labelField.frame = NSRect(x: 25, y: (h - 15) * 0.5, width: w - 30, height: 15)
    }
}

// MARK: - Unconfined Click-Through Open-Air 2D Gum Overlay Stage

private final class GumDragOverlayView: NSView {
    let sunSize: CGFloat = 90
    var anchorPt: CGPoint = .zero
    var fanScale: CGFloat = 1.0

    let anchorAuraLayer = CAGradientLayer()
    let bridgeGlowLayer = CALayer()
    let bridgeGradientLayer = CAGradientLayer()
    let bridgeMaskLayer = CAShapeLayer()
    let bridgeSheenLayer = CAShapeLayer()
    let fxHostLayer = CALayer()
    var fanPills: [GumActionDirection: GlossyFanPillView] = [:]
    let sunView = NSImageView(frame: .zero)

    private var displayedSprite: String = ""

    override var isFlipped: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.masksToBounds = false
        let scale = NSScreen.main?.backingScaleFactor ?? 2.0

        anchorAuraLayer.type = .radial
        anchorAuraLayer.startPoint = CGPoint(x: 0.5, y: 0.5)
        anchorAuraLayer.endPoint = CGPoint(x: 1.0, y: 1.0)
        anchorAuraLayer.contentsScale = scale
        anchorAuraLayer.zPosition = 1
        layer?.addSublayer(anchorAuraLayer)

        bridgeGlowLayer.masksToBounds = false
        bridgeGlowLayer.shadowOpacity = 0.58
        bridgeGlowLayer.shadowRadius = 14
        bridgeGlowLayer.shadowOffset = CGSize(width: 0, height: -2)
        bridgeGlowLayer.zPosition = 6
        layer?.addSublayer(bridgeGlowLayer)

        bridgeGradientLayer.mask = bridgeMaskLayer
        bridgeGradientLayer.contentsScale = scale
        bridgeMaskLayer.contentsScale = scale
        bridgeGlowLayer.addSublayer(bridgeGradientLayer)

        bridgeSheenLayer.fillColor = NSColor.clear.cgColor
        bridgeSheenLayer.strokeColor = NSColor.white.withAlphaComponent(0.88).cgColor
        bridgeSheenLayer.lineWidth = 3.5
        bridgeSheenLayer.lineCap = .round
        bridgeSheenLayer.shadowColor = NSColor.white.cgColor
        bridgeSheenLayer.shadowOpacity = 0.92
        bridgeSheenLayer.shadowRadius = 3.5
        bridgeSheenLayer.shadowOffset = .zero
        bridgeSheenLayer.contentsScale = scale
        bridgeSheenLayer.zPosition = 7
        layer?.addSublayer(bridgeSheenLayer)

        for dir in GumActionDirection.allCases {
            let pill = GlossyFanPillView(direction: dir)
            pill.layer?.zPosition = 11
            pill.layer?.opacity = 0.0
            addSubview(pill)
            fanPills[dir] = pill
        }

        fxHostLayer.contentsScale = scale
        fxHostLayer.masksToBounds = false
        fxHostLayer.zPosition = 13
        layer?.addSublayer(fxHostLayer)

        sunView.imageScaling = .scaleProportionallyUpOrDown
        sunView.wantsLayer = true
        sunView.layer?.masksToBounds = false
        sunView.layer?.zPosition = 16
        sunView.layer?.shadowColor = NSColor.black.cgColor
        sunView.layer?.shadowOpacity = 0.24
        sunView.layer?.shadowRadius = 10
        sunView.layer?.shadowOffset = CGSize(width: 0, height: -5)
        addSubview(sunView)
    }

    required init?(coder: NSCoder) { fatalError() }

    func configureStage(
        size: CGSize,
        anchor: CGPoint,
        fanScale: CGFloat,
        language: AppLanguage,
        spriteName: String,
        direction: GumActionDirection
    ) {
        self.frame = NSRect(origin: .zero, size: size)
        self.anchorPt = anchor
        self.fanScale = fanScale

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        anchorAuraLayer.frame = CGRect(x: anchor.x - 49, y: anchor.y - 45, width: 98, height: 90)
        bridgeGlowLayer.frame = bounds
        bridgeGradientLayer.frame = bounds
        bridgeSheenLayer.frame = bounds
        fxHostLayer.frame = bounds
        bridgeMaskLayer.path = nil
        bridgeSheenLayer.path = nil
        bridgeGlowLayer.opacity = 0.0
        bridgeSheenLayer.opacity = 0.0
        sunView.layer?.transform = CATransform3DIdentity
        sunView.layer?.opacity = 1.0
        CATransaction.commit()

        sunView.frame = NSRect(
            x: anchor.x - sunSize * 0.5,
            y: anchor.y - sunSize * 0.5,
            width: sunSize,
            height: sunSize
        )

        let pillW: CGFloat = 92
        let pillH: CGFloat = 28
        for dir in GumActionDirection.allCases {
            guard let pill = fanPills[dir] else { continue }
            pill.updateLanguage(language)
            let off = dir.fanOffset(scale: fanScale)
            pill.frame = NSRect(
                x: anchor.x + off.x - pillW * 0.5,
                y: anchor.y + off.y - pillH * 0.5,
                width: pillW,
                height: pillH
            )
            pill.layer?.opacity = 0.0
            pill.layer?.transform = CATransform3DMakeScale(0.76, 0.76, 1)
        }

        setSprite(spriteName)
        applyColors(direction)
        applyAura(for: direction, intensity: 0.28)
    }

    func setSprite(_ name: String) {
        guard displayedSprite != name else { return }
        displayedSprite = name
        if let img = ClayAssets.image(named: name) {
            sunView.image = img
        }
    }

    func applyColors(_ dir: GumActionDirection) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        bridgeGradientLayer.colors = dir.gradientColors
        bridgeGlowLayer.shadowColor = dir.primaryNSColor.cgColor
        CATransaction.commit()
    }

    func applyAura(for dir: GumActionDirection, intensity: CGFloat) {
        let c = dir.primaryNSColor
        anchorAuraLayer.colors = [
            c.withAlphaComponent(intensity).cgColor,
            c.withAlphaComponent(intensity * 0.35).cgColor,
            c.withAlphaComponent(0.0).cgColor
        ]
    }

    func spawnSparkle(at pt: CGPoint, color: NSColor, size: CGFloat) {
        let scale = window?.backingScaleFactor ?? 2.0
        let star = CAShapeLayer()
        star.contentsScale = scale
        star.fillColor = color.cgColor
        star.shadowColor = NSColor.white.cgColor
        star.shadowOpacity = 0.92
        star.shadowRadius = 4
        star.shadowOffset = .zero

        let r = size * 0.5
        let ir = r * 0.24
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: -r))
        path.addLine(to: CGPoint(x: ir, y: -ir))
        path.addLine(to: CGPoint(x: r, y: 0))
        path.addLine(to: CGPoint(x: ir, y: ir))
        path.addLine(to: CGPoint(x: 0, y: r))
        path.addLine(to: CGPoint(x: -ir, y: ir))
        path.addLine(to: CGPoint(x: -r, y: 0))
        path.addLine(to: CGPoint(x: -ir, y: -ir))
        path.closeSubpath()

        star.path = path
        star.position = pt
        fxHostLayer.addSublayer(star)

        let sc = CAKeyframeAnimation(keyPath: "transform.scale")
        sc.values = [0.15, 1.18, 0.05]
        sc.keyTimes = [0, 0.35, 1.0]

        let rot = CABasicAnimation(keyPath: "transform.rotation.z")
        rot.fromValue = 0
        rot.toValue = Double.pi * 0.65

        let moveY = CABasicAnimation(keyPath: "position.y")
        moveY.fromValue = pt.y
        moveY.toValue = pt.y - CGFloat.random(in: 12...26)

        let op = CAKeyframeAnimation(keyPath: "opacity")
        op.values = [0.0, 1.0, 0.0]
        op.keyTimes = [0, 0.28, 1.0]

        let g = CAAnimationGroup()
        g.animations = [sc, rot, moveY, op]
        g.duration = 0.58
        g.timingFunction = CAMediaTimingFunction(name: .easeOut)
        g.isRemovedOnCompletion = false
        g.fillMode = .forwards
        star.add(g, forKey: "sparkle")

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.62) {
            star.removeFromSuperlayer()
        }
    }

    func spawnVortexAndSparkleBurst(at pt: CGPoint, dir: GumActionDirection) {
        let scale = window?.backingScaleFactor ?? 2.0

        for idx in 0..<2 {
            let r: CGFloat = idx == 0 ? 36 : 23
            let ring = CAShapeLayer()
            ring.contentsScale = scale
            ring.fillColor = NSColor.clear.cgColor
            ring.strokeColor = (idx == 0 ? dir.primaryNSColor : NSColor.white).withAlphaComponent(0.90).cgColor
            ring.lineWidth = idx == 0 ? 3.0 : 2.0
            ring.path = CGPath(ellipseIn: CGRect(x: -r, y: -r, width: r * 2, height: r * 2), transform: nil)
            ring.position = pt
            fxHostLayer.addSublayer(ring)

            let sc = CABasicAnimation(keyPath: "transform.scale")
            sc.fromValue = 1.12
            sc.toValue = 0.04
            let op = CABasicAnimation(keyPath: "opacity")
            op.fromValue = 0.94
            op.toValue = 0.0

            let g = CAAnimationGroup()
            g.animations = [sc, op]
            g.duration = 0.34
            g.beginTime = CACurrentMediaTime() + 0.05 + Double(idx) * 0.04
            g.timingFunction = CAMediaTimingFunction(name: .easeIn)
            g.isRemovedOnCompletion = false
            g.fillMode = .forwards
            ring.add(g, forKey: "vortex")

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.46) {
                ring.removeFromSuperlayer()
            }
        }

        for i in 0..<16 {
            let ang = (CGFloat(i) / 16.0) * .pi * 2.0 + CGFloat.random(in: -0.2...0.2)
            let dist = CGFloat.random(in: 16...52)
            let p = CGPoint(x: pt.x + cos(ang) * dist, y: pt.y + sin(ang) * dist)
            let col = (i % 2 == 0) ? NSColor.white : dir.sparkleNSColor
            spawnSparkle(at: p, color: col, size: CGFloat.random(in: 8...14))
        }
    }
}

private final class GumDragOverlayController {
    let panel: NSPanel
    let canvas: GumDragOverlayView
    private(set) var isActive = false
    private(set) var minDragX: CGFloat = -110
    private(set) var maxDragX: CGFloat = 260
    private(set) var minDragY: CGFloat = -55
    private(set) var maxDragY: CGFloat = 220

    init() {
        canvas = GumDragOverlayView(frame: NSRect(x: 0, y: 0, width: 520, height: 380))
        panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 520, height: 380),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.level = NSWindow.Level(rawValue: NSWindow.Level.floating.rawValue + 1)
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.hidesOnDeactivate = false
        panel.contentView = canvas
    }

    func open(
        anchorScreenPt: NSPoint,
        screen: NSScreen,
        language: AppLanguage,
        spriteName: String,
        direction: GumActionDirection
    ) {
        let vis = screen.visibleFrame
        let desiredMinX = anchorScreenPt.x - 280
        let desiredMaxX = anchorScreenPt.x + 280
        let desiredMinY = anchorScreenPt.y - 290
        let desiredMaxY = anchorScreenPt.y + 115

        let frameMinX = max(vis.minX + 4, desiredMinX)
        let frameMaxX = min(vis.maxX - 4, desiredMaxX)
        let frameMinY = max(vis.minY + 4, desiredMinY)
        let frameMaxY = min(vis.maxY - 2, desiredMaxY)

        let frame = NSRect(
            x: frameMinX,
            y: frameMinY,
            width: max(300, frameMaxX - frameMinX),
            height: max(280, frameMaxY - frameMinY)
        )

        // Exact flipped coordinates of anchor inside overlay (0.0px shift!)
        let anchorLocal = CGPoint(
            x: anchorScreenPt.x - frame.minX,
            y: frame.maxY - anchorScreenPt.y
        )

        // Ensure all 3 clock targets (10시 / 2시 / 6시) stay 100% below menu bar & inside the monitor!
        let availUp = frame.maxY - anchorScreenPt.y
        let availDown = anchorScreenPt.y - frame.minY
        let availRight = frame.maxX - anchorScreenPt.x
        let availLeft = anchorScreenPt.x - frame.minX
        let scaleU = (availUp - 22) / 62.0
        let scaleD = (availDown - 36) / 168.0
        let scaleR = (availRight - 54) / 146.0
        let scaleL = (availLeft - 54) / 146.0
        let fanScale = min(1.0, max(0.75, min(min(scaleU, scaleD), min(scaleR, scaleL))))

        // Generous soft drag bounds staying cleanly inside the overlay without clipping 햇님이
        let halfSun = canvas.sunSize * 0.52
        minDragX = -(anchorLocal.x - halfSun)
        maxDragX = (frame.width - anchorLocal.x) - halfSun
        minDragY = -(anchorLocal.y - halfSun)
        maxDragY = (frame.height - anchorLocal.y) - halfSun

        panel.setFrame(frame, display: false)
        canvas.configureStage(
            size: frame.size,
            anchor: anchorLocal,
            fanScale: fanScale,
            language: language,
            spriteName: spriteName,
            direction: direction
        )
        panel.orderFrontRegardless()
        isActive = true
    }

    func close() {
        guard isActive else { return }
        isActive = false
        panel.orderOut(nil)
    }
}

// MARK: - Main Compact Resting Slider + Free-Form 2D Drag Controller

final class SunGumSliderNSView: NSView {
    var onSnapDirection: ((GumActionDirection) -> Void)?
    var onPoke: (() -> Void)?
    var onToggleDrawer: (() -> Void)?

    private var trackHeight: CGFloat = 152
    private var currentWidth: CGFloat = 242
    private let sunSize: CGFloat = 90
    private let rightButtonWidth: CGFloat = 26
    private let localPadX: CGFloat = 18
    private let localPadY: CGFloat = 18
    private var teaseStepIndex: Int = 0

    private var currentLanguage: AppLanguage = .ko
    private var activeDirection: GumActionDirection = .allClean
    private var lockedDirection: GumActionDirection? = nil
    private var baseMascotName: String = "hwaek_idle"
    private var displayedMascotName: String = ""
    private var defaultHeadline: String = ""
    private var defaultSubtitle: String = ""
    private var isExpandedState: Bool = false
    private var isBusyState: Bool = false

    // Soft floating whisper-blur ONLY behind text when collapsed (zero hard box/border!)
    private let textHaloBlur = NSVisualEffectView(frame: .zero)
    private let textHaloTint = CALayer()

    // Resting / Idle-tease local layers
    private let sunAuraLayer = CAGradientLayer()
    private let localBridgeGlowLayer = CALayer()
    private let localBridgeGradientLayer = CAGradientLayer()
    private let localBridgeMaskLayer = CAShapeLayer()
    private let localBridgeSheenLayer = CAShapeLayer()
    private let localFxHostLayer = CALayer()

    private let headlineField = NSTextField(labelWithString: "")
    private let subtitleField = NSTextField(labelWithString: "")
    private let dotLayers: [CALayer] = [CALayer(), CALayer(), CALayer()]
    private let chevronButton = NSButton(frame: .zero)
    private let sunView = NSImageView(frame: .zero)

    // Unconfined open-air overlay active during drag / elastic spring / Pixar suction!
    private lazy var overlay = GumDragOverlayController()

    // Interaction state
    private enum DragMode { case none, sunGum, windowMove }
    private var dragMode: DragMode = .none
    private var didAutoSnap = false
    private var isHoveringSun = false
    private var startScreenX: CGFloat = 0
    private var startScreenY: CGFloat = 0
    private var lastStretchX: CGFloat = 0
    private var lastStretchY: CGFloat = 0
    private var maxMoved: CGFloat = 0
    private var lastHapticNotch: Int = 0
    private var lastSparkleTime: TimeInterval = 0

    // 120Hz Elastic Gum Spring + Organic Velocity Whip Physics
    private var stretchX: CGFloat = 0
    private var stretchY: CGFloat = 0
    private var velocityX: CGFloat = 0
    private var velocityY: CGFloat = 0
    private var whipX: CGFloat = 0
    private var whipY: CGFloat = 0
    private var whipVelX: CGFloat = 0
    private var whipVelY: CGFloat = 0
    private var targetX: CGFloat = 0
    private var targetY: CGFloat = 0
    private var physicsTimer: Timer?
    private var idleTeaseTimer: Timer?
    private var suctionTimer: Timer?
    private var suctionStartTime: TimeInterval = 0
    private var suctionOriginX: CGFloat = 0
    private var suctionOriginY: CGFloat = 0
    private var suctionDirection: GumActionDirection = .allClean
    private var isSuctionAnimating = false
    private var sunTrackingArea: NSTrackingArea?

    override var isFlipped: Bool { true }
    override var mouseDownCanMoveWindow: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupLayersAndViews()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupLayersAndViews()
    }

    deinit {
        physicsTimer?.invalidate()
        idleTeaseTimer?.invalidate()
        suctionTimer?.invalidate()
        overlay.close()
    }

    override func viewWillMove(toWindow newWindow: NSWindow?) {
        super.viewWillMove(toWindow: newWindow)
        if newWindow == nil {
            stopPhysics()
            suctionTimer?.invalidate()
            suctionTimer = nil
            overlay.close()
        }
    }

    private func setupLayersAndViews() {
        wantsLayer = true
        layer?.masksToBounds = false
        let scale = NSScreen.main?.backingScaleFactor ?? 2.0

        // 0. Feather-soft translucent pill ONLY behind text when collapsed
        textHaloBlur.material = .popover
        textHaloBlur.blendingMode = .behindWindow
        textHaloBlur.state = .active
        textHaloBlur.wantsLayer = true
        textHaloBlur.layer?.cornerRadius = 22
        textHaloBlur.layer?.masksToBounds = true
        textHaloBlur.layer?.zPosition = 0
        textHaloBlur.alphaValue = 0.74
        textHaloTint.backgroundColor = NSColor.windowBackgroundColor.withAlphaComponent(0.32).cgColor
        textHaloBlur.layer?.addSublayer(textHaloTint)
        addSubview(textHaloBlur)

        // 1. Soft Luminous Anchor Glow behind resting 햇님이
        sunAuraLayer.type = .radial
        sunAuraLayer.startPoint = CGPoint(x: 0.5, y: 0.5)
        sunAuraLayer.endPoint = CGPoint(x: 1.0, y: 1.0)
        sunAuraLayer.contentsScale = scale
        sunAuraLayer.zPosition = 1
        applyLocalAura(for: .allClean, intensity: 0.28)
        layer?.addSublayer(sunAuraLayer)

        // 2. Clean Centered Status Readout inside the compact pill below 햇님이
        headlineField.font = NSFont.systemFont(ofSize: 13.5, weight: .heavy)
        headlineField.textColor = .labelColor
        headlineField.alignment = .center
        headlineField.lineBreakMode = .byTruncatingTail
        headlineField.isEditable = false
        headlineField.isSelectable = false
        headlineField.drawsBackground = false
        headlineField.isBezeled = false
        headlineField.wantsLayer = true
        headlineField.layer?.zPosition = 2
        addSubview(headlineField)

        subtitleField.font = NSFont.systemFont(ofSize: 10.5, weight: .semibold)
        subtitleField.textColor = .secondaryLabelColor
        subtitleField.alignment = .center
        subtitleField.lineBreakMode = .byTruncatingTail
        subtitleField.isEditable = false
        subtitleField.isSelectable = false
        subtitleField.drawsBackground = false
        subtitleField.isBezeled = false
        subtitleField.wantsLayer = true
        subtitleField.layer?.zPosition = 2
        addSubview(subtitleField)

        // 3. Subtle 3-Color Glowing Clock Pearls orbiting 햇님이 at 12시 / 4시 / 7시!
        let dotColors: [NSColor] = [
            GumActionDirection.desktopTidy.primaryNSColor,
            GumActionDirection.allClean.primaryNSColor,
            GumActionDirection.appSpeed.primaryNSColor
        ]
        for (idx, dot) in dotLayers.enumerated() {
            dot.backgroundColor = dotColors[idx].withAlphaComponent(0.92).cgColor
            dot.cornerRadius = 3.25
            dot.contentsScale = scale
            dot.shadowColor = dotColors[idx].cgColor
            dot.shadowOpacity = 0.55
            dot.shadowRadius = 4.5
            dot.shadowOffset = .zero
            dot.zPosition = 3
            layer?.addSublayer(dot)
        }

        // 4. Bare Borderless Expand/Collapse Chevron
        chevronButton.isBordered = false
        chevronButton.bezelStyle = .regularSquare
        chevronButton.imagePosition = .imageOnly
        chevronButton.contentTintColor = .secondaryLabelColor
        chevronButton.target = self
        chevronButton.action = #selector(handleToggleClick)
        chevronButton.wantsLayer = true
        chevronButton.layer?.zPosition = 3
        addSubview(chevronButton)

        // 5. Local Glossy Bubblegum Bridge (used for gentle idle gum-peek tease!)
        localBridgeGlowLayer.masksToBounds = false
        localBridgeGlowLayer.shadowOpacity = 0.56
        localBridgeGlowLayer.shadowRadius = 11
        localBridgeGlowLayer.shadowOffset = CGSize(width: 0, height: -2)
        localBridgeGlowLayer.shadowColor = GumActionDirection.allClean.primaryNSColor.cgColor
        localBridgeGlowLayer.zPosition = 7
        layer?.addSublayer(localBridgeGlowLayer)

        localBridgeGradientLayer.colors = GumActionDirection.allClean.gradientColors
        localBridgeGradientLayer.startPoint = CGPoint(x: 0, y: 0.5)
        localBridgeGradientLayer.endPoint = CGPoint(x: 1, y: 0.5)
        localBridgeGradientLayer.mask = localBridgeMaskLayer
        localBridgeGradientLayer.contentsScale = scale
        localBridgeMaskLayer.contentsScale = scale
        localBridgeGlowLayer.addSublayer(localBridgeGradientLayer)

        localBridgeSheenLayer.fillColor = NSColor.clear.cgColor
        localBridgeSheenLayer.strokeColor = NSColor.white.withAlphaComponent(0.86).cgColor
        localBridgeSheenLayer.lineWidth = 3.2
        localBridgeSheenLayer.lineCap = .round
        localBridgeSheenLayer.shadowColor = NSColor.white.cgColor
        localBridgeSheenLayer.shadowOpacity = 0.90
        localBridgeSheenLayer.shadowRadius = 3.2
        localBridgeSheenLayer.shadowOffset = .zero
        localBridgeSheenLayer.contentsScale = scale
        localBridgeSheenLayer.zPosition = 8
        layer?.addSublayer(localBridgeSheenLayer)

        localFxHostLayer.contentsScale = scale
        localFxHostLayer.masksToBounds = false
        localFxHostLayer.zPosition = 12
        layer?.addSublayer(localFxHostLayer)

        // 6. Crisp Undistorted 86pt 햇님이 Resting Handle
        sunView.imageScaling = .scaleProportionallyUpOrDown
        sunView.wantsLayer = true
        sunView.layer?.masksToBounds = false
        sunView.layer?.zPosition = 16
        sunView.layer?.shadowColor = NSColor.black.cgColor
        sunView.layer?.shadowOpacity = 0.24
        sunView.layer?.shadowRadius = 10
        sunView.layer?.shadowOffset = CGSize(width: 0, height: -5)
        addSubview(sunView)

        layoutSublayersAndViews()
        renderLocalTease(0, y: 0)
        startIdleGumTease()
    }

    @objc private func handleToggleClick() {
        onToggleDrawer?()
    }

    private func applyLocalAura(for dir: GumActionDirection, intensity: CGFloat) {
        let c = dir.primaryNSColor
        sunAuraLayer.colors = [
            c.withAlphaComponent(intensity).cgColor,
            c.withAlphaComponent(intensity * 0.35).cgColor,
            c.withAlphaComponent(0.0).cgColor
        ]
    }

    func applyState(
        width: CGFloat,
        height: CGFloat,
        language: AppLanguage,
        mascotImageName: String,
        headline: String,
        subtitle: String,
        isExpanded: Bool,
        isBusy: Bool
    ) {
        let sizeChanged = abs(currentWidth - width) > 0.5 || abs(trackHeight - height) > 0.5
        currentWidth = width
        trackHeight = height
        currentLanguage = language
        baseMascotName = mascotImageName
        defaultHeadline = headline
        defaultSubtitle = subtitle
        isExpandedState = isExpanded
        isBusyState = isBusy

        textHaloBlur.isHidden = isExpanded

        if dragMode != .sunGum && !isSuctionAnimating {
            setSunSprite(mascotImageName)
            headlineField.stringValue = headline
            if !isHoveringSun {
                subtitleField.stringValue = subtitle
                subtitleField.textColor = .secondaryLabelColor
            }
        }

        let chevName = isExpanded ? "chevron.up" : "chevron.down"
        if let img = NSImage(systemSymbolName: chevName, accessibilityDescription: nil) {
            let cfg = NSImage.SymbolConfiguration(pointSize: 12, weight: .bold)
            chevronButton.image = img.withSymbolConfiguration(cfg)
        }
        chevronButton.toolTip = isExpanded
            ? language.t("접기", "Collapse")
            : language.t("세부 정리 & 설정", "Details & Settings")

        if sizeChanged {
            layoutSublayersAndViews()
            if !overlay.isActive {
                renderLocalTease(stretchX, y: stretchY)
            }
        }
    }

    private func setSunSprite(_ name: String) {
        if overlay.isActive {
            overlay.canvas.setSprite(name)
        }
        guard displayedMascotName != name else { return }
        displayedMascotName = name
        if let img = ClayAssets.image(named: name) {
            sunView.image = img
        }
    }

    override func layout() {
        super.layout()
        layoutSublayersAndViews()
    }

    private var sunCenterLocal: CGPoint {
        CGPoint(x: currentWidth * 0.5, y: 56.0)
    }

    private func layoutSublayersAndViews() {
        let w = currentWidth
        let h = trackHeight
        let sc = sunCenterLocal

        let localStage = CGRect(
            x: -localPadX,
            y: -localPadY,
            width: w + localPadX * 2,
            height: h + localPadY * 2
        )

        // Sleek centered milky status pill directly beneath 햇님이
        let pillW = min(w - 6, 232)
        let pillH: CGFloat = 44
        let pillX = (w - pillW) * 0.5
        let pillY: CGFloat = 104
        textHaloBlur.frame = NSRect(x: pillX, y: pillY, width: pillW, height: pillH)
        textHaloBlur.layer?.cornerRadius = pillH * 0.5

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        textHaloTint.frame = textHaloBlur.bounds
        sunAuraLayer.frame = CGRect(x: sc.x - 52, y: sc.y - 48, width: 104, height: 96)
        localBridgeGlowLayer.frame = localStage
        localBridgeGradientLayer.frame = CGRect(origin: .zero, size: localStage.size)
        localBridgeSheenLayer.frame = localStage
        localFxHostLayer.frame = localStage

        // 3 glowing clock pearls orbiting centered 햇님이 at 10시 · 2시 · 6시!
        let pearlRadius: CGFloat = 52.0
        let pearlSize: CGFloat = 6.5
        for (idx, dir) in GumActionDirection.allCases.enumerated() {
            if dir == .allClean {
                // 6시 pink pearl tucked crisply just below the center of the status pill!
                dotLayers[idx].frame = CGRect(x: sc.x - pearlSize * 0.5, y: pillY + pillH + 2.5, width: pearlSize, height: pearlSize)
            } else {
                let ang = dir.restingPearlAngleRadians
                let px = sc.x + cos(ang) * pearlRadius - pearlSize * 0.5
                let py = sc.y + sin(ang) * pearlRadius - pearlSize * 0.5
                dotLayers[idx].frame = CGRect(x: px, y: py, width: pearlSize, height: pearlSize)
            }
        }
        CATransaction.commit()

        let textInset: CGFloat = 28
        let textW = max(110, pillW - textInset * 2)
        headlineField.frame = NSRect(x: pillX + textInset, y: pillY + 6, width: textW, height: 18)
        subtitleField.frame = NSRect(x: pillX + textInset, y: pillY + 25, width: textW, height: 14)
        chevronButton.frame = NSRect(x: pillX + pillW - rightButtonWidth - 5, y: pillY + (pillH - 28) * 0.5, width: rightButtonWidth, height: 28)

        sunView.frame = NSRect(
            x: sc.x - sunSize * 0.5,
            y: sc.y - sunSize * 0.5,
            width: sunSize,
            height: sunSize
        )
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let existing = sunTrackingArea { removeTrackingArea(existing) }
        let sc = sunCenterLocal
        let area = NSTrackingArea(
            rect: NSRect(x: sc.x - sunSize * 0.56, y: sc.y - sunSize * 0.56, width: sunSize * 1.12, height: sunSize * 1.12),
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        sunTrackingArea = area
    }

    // MARK: - Idle Glossy Gum Peek Tease

    private func startIdleGumTease() {
        idleTeaseTimer?.invalidate()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { [weak self] in
            self?.playOneIdleTease()
        }
        let timer = Timer(timeInterval: 4.8, repeats: true) { [weak self] _ in
            self?.playOneIdleTease()
        }
        RunLoop.main.add(timer, forMode: .common)
        idleTeaseTimer = timer
    }

    private func playOneIdleTease() {
        guard window?.isVisible == true,
              dragMode == .none,
              !overlay.isActive,
              !isHoveringSun,
              !isSuctionAnimating,
              !isBusyState else { return }

        // Gently peek in alternating 12시 / 4시 / 7시 directions to tease the 3-way clock stretch!
        let dirs = GumActionDirection.allCases
        let dir = dirs[teaseStepIndex % dirs.count]
        teaseStepIndex += 1
        let ang = dir.fanAngleRadians
        localBridgeGradientLayer.colors = dir.gradientColors
        localBridgeGlowLayer.shadowColor = dir.primaryNSColor.cgColor

        animateSpring(toX: cos(ang) * 14.0, toY: sin(ang) * 14.0, velX: cos(ang) * 58, velY: sin(ang) * 58)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.52) { [weak self] in
            guard let self, self.dragMode == .none, !self.overlay.isActive, !self.isHoveringSun, !self.isSuctionAnimating else { return }
            self.animateSpring(toX: 0, toY: 0, velX: -cos(ang) * 48, velY: -sin(ang) * 48)
        }
    }

    override func mouseEntered(with event: NSEvent) {
        guard dragMode == .none, !isSuctionAnimating else { return }
        isHoveringSun = true
        NSCursor.openHand.set()
        subtitleField.stringValue = currentLanguage.t("10시 · 2시 · 6시로 쭈욱— 늘려요", "Pull 10 · 2 · 6 o'clock—")
        subtitleField.textColor = GumActionDirection.allClean.primaryNSColor
        if !isBusyState && !overlay.isActive {
            animateSpring(toX: 0, toY: 8.0, velX: 0, velY: 44)
        }
    }

    override func mouseExited(with event: NSEvent) {
        guard dragMode == .none, !isSuctionAnimating else { return }
        isHoveringSun = false
        NSCursor.arrow.set()
        subtitleField.stringValue = defaultSubtitle
        subtitleField.textColor = .secondaryLabelColor
        if !overlay.isActive {
            animateSpring(toX: 0, toY: 0, velX: 0, velY: 0)
        }
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        let local = convert(point, from: superview)
        if chevronButton.frame.contains(local) {
            return chevronButton
        }
        let hitBounds = bounds.insetBy(dx: -6, dy: -6)
        return hitBounds.contains(local) ? self : nil
    }

    // MARK: - Open-Air Overlay Handoff (0.0px shift!)

    private func anchorPointInScreen() -> NSPoint? {
        guard let win = window else { return nil }
        let ptInWin = convert(sunCenterLocal, to: nil)
        return win.convertPoint(toScreen: ptInWin)
    }

    private func engageOverlayStage() {
        guard !overlay.isActive,
              let screenPt = anchorPointInScreen(),
              let screen = window?.screen ?? NSScreen.main ?? NSScreen.screens.first else { return }

        // Hide resting local 햇님이 + local tease bridge in the exact same frame overlay appears!
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        localBridgeMaskLayer.path = nil
        localBridgeSheenLayer.path = nil
        localBridgeGlowLayer.opacity = 0.0
        localBridgeSheenLayer.opacity = 0.0
        sunView.isHidden = true
        sunAuraLayer.opacity = 0.0
        CATransaction.commit()

        overlay.open(
            anchorScreenPt: screenPt,
            screen: screen,
            language: currentLanguage,
            spriteName: displayedMascotName.isEmpty ? baseMascotName : displayedMascotName,
            direction: activeDirection
        )
    }

    private func disengageOverlayStage() {
        guard overlay.isActive else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        sunView.isHidden = false
        sunView.layer?.transform = CATransform3DIdentity
        sunView.layer?.opacity = 1.0
        sunAuraLayer.opacity = 1.0
        localBridgeMaskLayer.path = nil
        localBridgeSheenLayer.path = nil
        localBridgeGlowLayer.opacity = 0.0
        localBridgeSheenLayer.opacity = 0.0
        CATransaction.commit()
        overlay.close()
    }

    // MARK: - 120Hz Free-Form 2D Elastic Dragging

    private func evaluateLockedDirection(x: CGFloat, y: CGFloat) -> (direction: GumActionDirection?, distToPill: CGFloat) {
        let pullDist = hypot(x, y)
        // Equal 360° clock locking once stretched >52pt in ANY direction toward 12시 / 4시 / 7시!
        guard pullDist > 52 else {
            return (nil, .greatestFiniteMagnitude)
        }
        let scale = overlay.canvas.fanScale
        var bestDir: GumActionDirection = .allClean
        var bestDist: CGFloat = .greatestFiniteMagnitude
        for dir in GumActionDirection.allCases {
            let p = dir.fanOffset(scale: scale)
            let d = hypot(x - p.x, y - p.y)
            if d < bestDist {
                bestDist = d
                bestDir = dir
            }
        }
        return (bestDir, bestDist)
    }

    override func mouseDown(with event: NSEvent) {
        guard !isSuctionAnimating else { return }
        let local = convert(event.locationInWindow, from: nil)
        let distFromSun = hypot(local.x - sunCenterLocal.x, local.y - sunCenterLocal.y)

        if distFromSun <= sunSize * 0.56 {
            stopPhysics()
            let pt = NSEvent.mouseLocation
            startScreenX = pt.x - stretchX
            startScreenY = pt.y + stretchY
            lastStretchX = stretchX
            lastStretchY = stretchY
            whipX = 0
            whipY = 0
            whipVelX = 0
            whipVelY = 0
            maxMoved = 0
            dragMode = .sunGum
            didAutoSnap = false
            lastHapticNotch = 0
            lockedDirection = nil
            activeDirection = .allClean
            NSCursor.closedHand.set()

            engageOverlayStage()
            startPhysicsLoop()
            renderOverlayStretch(x: stretchX, y: stretchY, liveDragging: true)
        } else {
            dragMode = .windowMove
            window?.performDrag(with: event)
            dragMode = .none
        }
    }

    override func mouseDragged(with event: NSEvent) {
        guard dragMode == .sunGum, !didAutoSnap, !isBusyState else { return }

        let pt = NSEvent.mouseLocation
        let rawX = pt.x - startScreenX
        let rawY = -(pt.y - startScreenY) // Flipped: +Y is down, -Y is up (12시!)
        let rawDist = hypot(rawX, rawY)
        maxMoved = max(maxMoved, rawDist)

        // Symmetrical, silky 360° asymptotic rubber stretch (260pt reach in ALL directions!)
        var dispX: CGFloat = 0
        var dispY: CGFloat = 0
        if rawDist > 0.001 {
            let dirX = rawX / rawDist
            let dirY = rawY / rawDist
            let maxReach: CGFloat = 260.0
            let elasticDist = maxReach * tanh(rawDist / (maxReach * 0.90))
            dispX = dirX * elasticDist
            dispY = dirY * elasticDist
        }

        // Softly cushion against overlay boundaries so 햇님이 never clips
        dispX = softClamp(dispX, minVal: overlay.minDragX, maxVal: overlay.maxDragX)
        dispY = softClamp(dispY, minVal: overlay.minDragY, maxVal: overlay.maxDragY)

        // Inject perpendicular inertia into the elastic gum whip so waving curves the strand organically!
        let stepX = dispX - lastStretchX
        let stepY = dispY - lastStretchY
        lastStretchX = dispX
        lastStretchY = dispY

        whipVelX = max(-440, min(440, whipVelX - stepX * 15.5))
        whipVelY = max(-440, min(440, whipVelY - stepY * 15.5))

        stretchX = dispX
        stretchY = dispY

        let (newLocked, _) = evaluateLockedDirection(x: dispX, y: dispY)
        let visualDir = newLocked ?? .allClean
        if newLocked != lockedDirection {
            lockedDirection = newLocked
            if visualDir != activeDirection {
                activeDirection = visualDir
                overlay.canvas.applyColors(visualDir)
            }
            if newLocked != nil {
                NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
            }
        }

        renderOverlayStretch(x: dispX, y: dispY, liveDragging: true)

        let tension = min(1.0, hypot(dispX, dispY) / (215.0 * overlay.canvas.fanScale))
        let notch = Int(tension * 5.0)
        if notch > lastHapticNotch && notch <= 4 {
            NSHapticFeedbackManager.defaultPerformer.perform(
                notch >= 3 ? .levelChange : .alignment,
                performanceTime: .now
            )
        }
        lastHapticNotch = notch

        // Glittering 4-point sparkles spawning right along the curving 2D bubblegum strand!
        let now = CACurrentMediaTime()
        if tension > 0.12 && now - lastSparkleTime > 0.044 {
            lastSparkleTime = now
            let a = overlay.canvas.anchorPt
            let t = CGFloat.random(in: 0.20...0.95)
            let curveFactor = 4.0 * t * (1.0 - t)
            let sx = a.x + dispX * t + whipX * curveFactor + CGFloat.random(in: -14...14)
            let sy = a.y + dispY * t + whipY * curveFactor + CGFloat.random(in: -14...14)
            let col = Bool.random() ? NSColor.white : visualDir.sparkleNSColor
            overlay.canvas.spawnSparkle(at: CGPoint(x: sx, y: sy), color: col, size: CGFloat.random(in: 7...14))
        }

        // Let the user savor stretching as far as they want; extreme slingshot break (>248pt) auto-snaps!
        if let target = newLocked, hypot(dispX, dispY) >= 248.0 * overlay.canvas.fanScale {
            didAutoSnap = true
            dragMode = .none
            NSCursor.arrow.set()
            startPixarSuctionAndClean(direction: target)
        }
    }

    override func mouseUp(with event: NSEvent) {
        guard dragMode == .sunGum || didAutoSnap else { return }
        let wasAutoSnapped = didAutoSnap
        dragMode = .none
        didAutoSnap = false
        NSCursor.arrow.set()

        if wasAutoSnapped { return }

        if maxMoved < 5.0 {
            stopPhysics()
            stretchX = 0
            stretchY = 0
            disengageOverlayStage()
            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
            NSSound(named: "Tink")?.play()
            playPokeSquish()
            onPoke?()
            return
        }

        let (target, distToPill) = evaluateLockedDirection(x: stretchX, y: stretchY)
        let pullDist = hypot(stretchX, stretchY)
        let dirThreshold = (target?.fanDistance ?? 164.0) * 0.68 * overlay.canvas.fanScale

        if !isBusyState, let dir = target, (distToPill <= 76.0 || pullDist >= dirThreshold) {
            startPixarSuctionAndClean(direction: dir)
        } else {
            if pullDist > 26 {
                NSSound(named: "Tink")?.play()
                NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
            }
            hideOverlayFanPills()
            setSunSprite(baseMascotName)
            subtitleField.stringValue = defaultSubtitle
            subtitleField.textColor = .secondaryLabelColor
            lockedDirection = nil
            activeDirection = .allClean
            overlay.canvas.applyColors(.allClean)
            let backScale: CGFloat = min(220.0, pullDist * 1.15)
            let inv = pullDist > 1 ? (-backScale / pullDist) : 0
            velocityX = stretchX * inv
            velocityY = stretchY * inv
            targetX = 0
            targetY = 0
            startPhysicsLoop()
        }
    }

    private func softClamp(_ value: CGFloat, minVal: CGFloat, maxVal: CGFloat) -> CGFloat {
        let cushion: CGFloat = 22.0
        if value > maxVal - cushion {
            let over = value - (maxVal - cushion)
            return (maxVal - cushion) + cushion * tanh(over / cushion)
        }
        if value < minVal + cushion {
            let under = (minVal + cushion) - value
            return (minVal + cushion) - cushion * tanh(under / cushion)
        }
        return value
    }

    private func hideOverlayFanPills() {
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.16
            for (_, pill) in overlay.canvas.fanPills {
                pill.animator().alphaValue = 0.0
                pill.layer?.transform = CATransform3DMakeScale(0.76, 0.76, 1)
            }
        }
    }

    private func playPokeSquish() {
        let cx = sunSize * 0.5
        let cy = sunSize * 0.5
        let anim = CAKeyframeAnimation(keyPath: "transform")
        func makeT(_ sx: CGFloat, _ sy: CGFloat, _ rot: CGFloat) -> NSValue {
            var t = CATransform3DIdentity
            t = CATransform3DTranslate(t, cx, cy, 0)
            t = CATransform3DRotate(t, rot, 0, 0, 1)
            t = CATransform3DScale(t, sx, sy, 1)
            t = CATransform3DTranslate(t, -cx, -cy, 0)
            return NSValue(caTransform3D: t)
        }
        anim.values = [
            makeT(1.0, 1.0, 0),
            makeT(1.16, 0.86, -0.06),
            makeT(0.92, 1.09, 0.05),
            makeT(1.04, 0.96, -0.02),
            makeT(1.0, 1.0, 0)
        ]
        anim.duration = 0.36
        anim.timingFunction = CAMediaTimingFunction(name: .easeOut)
        sunView.layer?.add(anim, forKey: "pokeJelly")

        let ox = localPadX + sunCenterLocal.x
        let oy = localPadY + sunCenterLocal.y
        for _ in 0..<4 {
            spawnLocalSparkle(
                at: CGPoint(x: ox + CGFloat.random(in: -28...28), y: oy + CGFloat.random(in: -28...28)),
                color: .white,
                size: CGFloat.random(in: 7...11)
            )
        }
    }

    private func spawnLocalSparkle(at pt: CGPoint, color: NSColor, size: CGFloat) {
        let scale = window?.backingScaleFactor ?? 2.0
        let star = CAShapeLayer()
        star.contentsScale = scale
        star.fillColor = color.cgColor
        star.shadowColor = NSColor.white.cgColor
        star.shadowOpacity = 0.90
        star.shadowRadius = 4
        star.shadowOffset = .zero

        let r = size * 0.5
        let ir = r * 0.24
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: -r))
        path.addLine(to: CGPoint(x: ir, y: -ir))
        path.addLine(to: CGPoint(x: r, y: 0))
        path.addLine(to: CGPoint(x: ir, y: ir))
        path.addLine(to: CGPoint(x: 0, y: r))
        path.addLine(to: CGPoint(x: -ir, y: ir))
        path.addLine(to: CGPoint(x: -r, y: 0))
        path.addLine(to: CGPoint(x: -ir, y: -ir))
        path.closeSubpath()

        star.path = path
        star.position = pt
        localFxHostLayer.addSublayer(star)

        let sc = CAKeyframeAnimation(keyPath: "transform.scale")
        sc.values = [0.15, 1.15, 0.05]
        sc.keyTimes = [0, 0.35, 1.0]
        let op = CAKeyframeAnimation(keyPath: "opacity")
        op.values = [0.0, 1.0, 0.0]
        op.keyTimes = [0, 0.28, 1.0]
        let g = CAAnimationGroup()
        g.animations = [sc, op]
        g.duration = 0.52
        g.timingFunction = CAMediaTimingFunction(name: .easeOut)
        g.isRemovedOnCompletion = false
        g.fillMode = .forwards
        star.add(g, forKey: "sparkle")

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.56) {
            star.removeFromSuperlayer()
        }
    }

    // MARK: - Render Local Idle Tease (No Overlay Needed!)

    private func renderLocalTease(_ x: CGFloat, y: CGFloat) {
        let dist = hypot(x, y)
        let tension = min(1.0, dist / 150.0)
        let anchor = CGPoint(x: localPadX + sunCenterLocal.x, y: localPadY + sunCenterLocal.y)
        let head = CGPoint(x: localPadX + sunCenterLocal.x + x, y: localPadY + sunCenterLocal.y + y)

        CATransaction.begin()
        CATransaction.setDisableActions(true)

        if dist > 3.5, let res = makeFreeformGumPaths(from: anchor, to: head, whip: .zero, tension: tension) {
            localBridgeMaskLayer.path = res.body
            localBridgeSheenLayer.path = res.sheen
            localBridgeGlowLayer.opacity = 1.0
            localBridgeSheenLayer.opacity = Float(min(0.92, 0.42 + tension * 0.50))
        } else {
            localBridgeMaskLayer.path = nil
            localBridgeSheenLayer.path = nil
            localBridgeGlowLayer.opacity = 0.0
            localBridgeSheenLayer.opacity = 0.0
        }

        let gentleSquish = pow(tension, 0.9) * 0.10
        let cx = sunSize * 0.5
        let cy = sunSize * 0.5
        var t = CATransform3DIdentity
        t = CATransform3DTranslate(t, x + cx, y + cy, 0)
        t = CATransform3DScale(t, 1.0 + gentleSquish, 1.0 - gentleSquish * 0.72, 1)
        t = CATransform3DTranslate(t, -cx, -cy, 0)
        sunView.layer?.transform = t
        CATransaction.commit()
    }

    // MARK: - Render Open-Air Free-Form 2D Gum Overlay!

    private func renderOverlayStretch(x: CGFloat, y: CGFloat, liveDragging: Bool) {
        guard overlay.isActive else { return }
        let canvas = overlay.canvas
        let anchor = canvas.anchorPt
        let head = CGPoint(x: anchor.x + x, y: anchor.y + y)
        let dist = hypot(x, y)
        let tension = min(1.0, dist / (215.0 * canvas.fanScale))
        let visualDir = lockedDirection ?? activeDirection

        CATransaction.begin()
        CATransaction.setDisableActions(true)

        // 1. Thick, Juicy, Free-Flowing 360° Glossy Bubblegum Bridge + White Specular Highlight!
        if dist > 3.5,
           let res = makeFreeformGumPaths(
               from: anchor,
               to: head,
               whip: CGPoint(x: whipX, y: whipY),
               tension: tension
           ) {
            canvas.bridgeMaskLayer.path = res.body
            canvas.bridgeSheenLayer.path = res.sheen
            canvas.bridgeGlowLayer.opacity = 1.0
            canvas.bridgeSheenLayer.opacity = Float(min(0.95, 0.44 + tension * 0.50))

            // Align two-tone candy gradient dynamically along the true 360° pull vector!
            let bw = max(1.0, canvas.bounds.width)
            let bh = max(1.0, canvas.bounds.height)
            let sp = CGPoint(x: min(1, max(0, anchor.x / bw)), y: min(1, max(0, anchor.y / bh)))
            let ep = CGPoint(x: min(1, max(0, head.x / bw)), y: min(1, max(0, head.y / bh)))
            canvas.bridgeGradientLayer.startPoint = sp
            canvas.bridgeGradientLayer.endPoint = ep
        } else {
            canvas.bridgeMaskLayer.path = nil
            canvas.bridgeSheenLayer.path = nil
            canvas.bridgeGlowLayer.opacity = 0.0
            canvas.bridgeSheenLayer.opacity = 0.0
        }

        // 2. Dynamic Luminous Anchor Aura
        canvas.applyAura(for: visualDir, intensity: 0.28 + tension * 0.42)

        // 3. Cute, Tasteful, UNDISTORTED 햇님이 with playful 2D lean & subtle tension tremble!
        let gentleSquish = pow(tension, 0.9) * 0.12
        let scaleX: CGFloat = 1.0 + gentleSquish
        let scaleY: CGFloat = 1.0 - gentleSquish * 0.72
        let tiltAngle: CGFloat = max(-0.26, min(0.26, (x / 180.0) * 0.14 + (y / 180.0) * 0.12))
        let tremble: CGFloat = (liveDragging && tension > 0.58)
            ? CGFloat(sin(CACurrentMediaTime() * 58.0)) * (tension - 0.58) * 3.2
            : 0

        let cx = sunSize * 0.5
        let cy = sunSize * 0.5
        var t = CATransform3DIdentity
        t = CATransform3DTranslate(t, x + cx, y + tremble + cy, 0)
        t = CATransform3DRotate(t, tiltAngle, 0, 0, 1)
        t = CATransform3DScale(t, scaleX, scaleY, 1)
        t = CATransform3DTranslate(t, -cx, -cy, 0)
        canvas.sunView.layer?.transform = t
        canvas.sunView.layer?.opacity = 1.0

        if tension > 0.05 {
            canvas.sunView.layer?.shadowColor = visualDir.primaryNSColor.cgColor
            canvas.sunView.layer?.shadowOpacity = Float(0.36 + tension * 0.46)
            canvas.sunView.layer?.shadowRadius = 10 + tension * 12
            canvas.sunView.layer?.shadowOffset = CGSize(width: 0, height: -2)
        } else {
            canvas.sunView.layer?.shadowColor = NSColor.black.cgColor
            canvas.sunView.layer?.shadowOpacity = 0.24
            canvas.sunView.layer?.shadowRadius = 10
            canvas.sunView.layer?.shadowOffset = CGSize(width: 0, height: -5)
        }

        // 4. Open-Air Wide Curved Radial Fan Pills — magnetic glow & gentle pull toward 햇님이!
        for targetDir in GumActionDirection.allCases {
            guard let pill = canvas.fanPills[targetDir] else { continue }
            if liveDragging && dist > 16 {
                let reveal = min(1.0, (dist - 16.0) / 30.0)
                let isSelected = (lockedDirection == targetDir)
                let baseOp: Float = isSelected ? 1.0 : (lockedDirection == nil ? 0.62 : 0.40)
                pill.layer?.opacity = Float(reveal) * baseOp

                let pScale: CGFloat = isSelected ? (0.98 + reveal * 0.16) : (0.84 + reveal * 0.08)
                // Subtle magnetic lean toward 햇님이 when selected!
                let pillOff = targetDir.fanOffset(scale: canvas.fanScale)
                let magX = isSelected ? max(-10, min(10, (x - pillOff.x) * 0.07)) : 0
                let magY = isSelected ? max(-10, min(10, (y - pillOff.y) * 0.07)) : 0

                let pcx = pill.bounds.width * 0.5
                let pcy = pill.bounds.height * 0.5
                var pt = CATransform3DIdentity
                pt = CATransform3DTranslate(pt, magX + pcx, magY + pcy, 0)
                pt = CATransform3DScale(pt, pScale, pScale, 1)
                pt = CATransform3DTranslate(pt, -pcx, -pcy, 0)
                pill.layer?.transform = pt
            } else {
                pill.layer?.opacity = 0.0
                pill.layer?.transform = CATransform3DMakeScale(0.76, 0.76, 1)
            }
        }

        let restAlpha = Float(max(0.0, 1.0 - tension * 3.0))
        for dot in dotLayers { dot.opacity = restAlpha }
        CATransaction.commit()

        // Smoothly fade center bar text & whisper halo so stretched gum shines completely unobstructed!
        let hintAlpha = max(0.0, 1.0 - tension * 1.65)
        headlineField.alphaValue = hintAlpha
        subtitleField.alphaValue = hintAlpha
        if !isExpandedState {
            textHaloBlur.alphaValue = 0.74 * hintAlpha
        }

        // Live facial expression progression while stretching!
        if liveDragging {
            if tension >= 0.62 {
                setSunSprite("hwaek_overloaded")
                subtitleField.stringValue = visualDir.pullingHint(for: currentLanguage)
                subtitleField.textColor = visualDir.primaryNSColor
            } else if tension >= 0.16 {
                setSunSprite("hwaek_vision")
                subtitleField.stringValue = visualDir.pullingHint(for: currentLanguage)
                subtitleField.textColor = visualDir.primaryNSColor
            } else {
                setSunSprite(baseMascotName)
            }
        }
    }

    // MARK: - 120Hz Directional 4-Beat Pixar Suction ("엇?! -> 슈우우욱 쏙! -> 뿅!")

    private func startPixarSuctionAndClean(direction: GumActionDirection) {
        stopPhysics()
        isSuctionAnimating = true
        suctionStartTime = CACurrentMediaTime()
        let pillOff = direction.fanOffset(scale: overlay.canvas.fanScale)
        // Smoothly vortex right where 햇님이 is (pulled slightly toward the chosen pill)
        suctionOriginX = stretchX * 0.65 + pillOff.x * 0.35
        suctionOriginY = stretchY * 0.65 + pillOff.y * 0.35
        suctionDirection = direction

        NSHapticFeedbackManager.defaultPerformer.perform(.levelChange, performanceTime: .now)
        NSSound(named: "Pop")?.play()

        hideOverlayFanPills()

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        overlay.canvas.bridgeMaskLayer.path = nil
        overlay.canvas.bridgeSheenLayer.path = nil
        overlay.canvas.bridgeGlowLayer.opacity = 0.0
        overlay.canvas.bridgeSheenLayer.opacity = 0.0
        CATransaction.commit()

        let vortexPt = CGPoint(
            x: overlay.canvas.anchorPt.x + suctionOriginX,
            y: overlay.canvas.anchorPt.y + suctionOriginY
        )
        overlay.canvas.spawnVortexAndSparkleBurst(at: vortexPt, dir: direction)
        onSnapDirection?(direction)

        suctionTimer?.invalidate()
        let timer = Timer(timeInterval: 1.0 / 120.0, repeats: true) { [weak self] _ in
            self?.stepPixarSuction()
        }
        RunLoop.main.add(timer, forMode: .common)
        suctionTimer = timer
    }

    private func stepPixarSuction() {
        let elapsed = CACurrentMediaTime() - suctionStartTime
        let cx = sunSize * 0.5
        let cy = sunSize * 0.5
        let canvas = overlay.canvas

        CATransaction.begin()
        CATransaction.setDisableActions(true)

        if elapsed < 0.08 {
            let p = CGFloat(elapsed / 0.08)
            let hop = sin(p * .pi * 0.5)
            setSunSprite("hwaek_vision")
            var t = CATransform3DIdentity
            t = CATransform3DTranslate(t, suctionOriginX + cx, suctionOriginY - hop * 10.0 + cy, 0)
            t = CATransform3DRotate(t, -hop * 0.14, 0, 0, 1)
            t = CATransform3DScale(t, 1.0 - hop * 0.10, 1.0 + hop * 0.16, 1)
            t = CATransform3DTranslate(t, -cx, -cy, 0)
            canvas.sunView.layer?.transform = t
            canvas.sunView.layer?.opacity = 1.0
        } else if elapsed < 0.36 {
            let p = CGFloat((elapsed - 0.08) / 0.28)
            let accel = pow(p, 2.2)
            let ang = p * .pi * 2.5
            let rad = (1.0 - accel) * 12.0
            let shrink = max(0.02, 1.0 - accel * 0.98)
            let sx = shrink * (1.0 + sin(p * .pi) * 0.42)
            let sy = shrink * max(0.32, 1.0 - sin(p * .pi) * 0.36)
            let tx = suctionOriginX + accel * 10.0 + cos(ang) * rad
            let ty = suctionOriginY - 10.0 * (1.0 - accel) + sin(ang) * rad * 0.72

            setSunSprite("hwaek_overloaded")
            var t = CATransform3DIdentity
            t = CATransform3DTranslate(t, tx + cx, ty + cy, 0)
            t = CATransform3DRotate(t, -0.14 + accel * 10.5, 0, 0, 1)
            t = CATransform3DScale(t, sx, sy, 1)
            t = CATransform3DTranslate(t, -cx, -cy, 0)
            canvas.sunView.layer?.transform = t
            canvas.sunView.layer?.opacity = Float(p < 0.80 ? 1.0 : max(0.0, 1.0 - (p - 0.80) / 0.20))
        } else if elapsed < 0.44 {
            canvas.sunView.layer?.opacity = 0.0
            headlineField.alphaValue = 1.0
            subtitleField.alphaValue = 1.0
            if !isExpandedState { textHaloBlur.alphaValue = 0.74 }
            for dot in dotLayers { dot.opacity = 1.0 }
            subtitleField.stringValue = defaultSubtitle
            subtitleField.textColor = .secondaryLabelColor
        } else if elapsed < 0.86 {
            let p = CGFloat((elapsed - 0.44) / 0.42)
            let rise = 1.0 - exp(-p * 7.2) * cos(p * .pi * 2.2)
            let jelly = exp(-p * 5.8) * sin(p * .pi * 3.0)
            let baseS = 0.20 + rise * 0.80
            let sx = baseS * (1.0 - jelly * 0.16)
            let sy = baseS * (1.0 + jelly * 0.18)
            let dy = (1.0 - min(1.0, p * 2.4)) * 12.0

            setSunSprite("hwaek_airpods")
            var t = CATransform3DIdentity
            t = CATransform3DTranslate(t, cx, dy + cy, 0)
            t = CATransform3DRotate(t, jelly * 0.10, 0, 0, 1)
            t = CATransform3DScale(t, sx, sy, 1)
            t = CATransform3DTranslate(t, -cx, -cy, 0)
            canvas.sunView.layer?.transform = t
            canvas.sunView.layer?.opacity = Float(min(1.0, p * 5.0))
        } else {
            suctionTimer?.invalidate()
            suctionTimer = nil
            isSuctionAnimating = false
            stretchX = 0
            stretchY = 0
            velocityX = 0
            velocityY = 0
            whipX = 0
            whipY = 0
            whipVelX = 0
            whipVelY = 0
            lockedDirection = nil
            activeDirection = .allClean
            applyLocalAura(for: .allClean, intensity: 0.28)
            headlineField.alphaValue = 1.0
            subtitleField.alphaValue = 1.0
            if !isExpandedState { textHaloBlur.alphaValue = 0.74 }
            for dot in dotLayers { dot.opacity = 1.0 }
            setSunSprite(baseMascotName)
            disengageOverlayStage()
        }

        CATransaction.commit()
    }

    // MARK: - 120Hz Elastic Gum Spring & Organic Whip Loop

    private func animateSpring(toX newTargetX: CGFloat, toY newTargetY: CGFloat, velX: CGFloat, velY: CGFloat) {
        targetX = newTargetX
        targetY = newTargetY
        if abs(velX) > 0.1 { velocityX = velX }
        if abs(velY) > 0.1 { velocityY = velY }
        startPhysicsLoop()
    }

    private func startPhysicsLoop() {
        guard physicsTimer == nil else { return }
        let timer = Timer(timeInterval: 1.0 / 120.0, repeats: true) { [weak self] _ in
            self?.stepPhysics()
        }
        RunLoop.main.add(timer, forMode: .common)
        physicsTimer = timer
    }

    private func stepPhysics() {
        let dt: CGFloat = 1.0 / 120.0

        // 1. Update elastic whip spring (gives liquid-candy lag & wiggle while dragging & snapping!)
        let whipStiffness: CGFloat = 190.0
        let whipDamping: CGFloat = 11.5
        whipVelX += (-whipStiffness * whipX - whipDamping * whipVelX) * dt
        whipVelY += (-whipStiffness * whipY - whipDamping * whipVelY) * dt
        whipX = max(-52, min(52, whipX + whipVelX * dt))
        whipY = max(-52, min(52, whipY + whipVelY * dt))

        if dragMode == .sunGum {
            // Live drag: only re-render whip oscillation cleanly at 120Hz
            renderOverlayStretch(x: stretchX, y: stretchY, liveDragging: true)
            return
        }

        // 2. Elastic 2D spring rebound back to target
        let stiffness: CGFloat = 310.0
        let damping: CGFloat = 13.5

        let ax = -stiffness * (stretchX - targetX) - damping * velocityX
        velocityX += ax * dt
        stretchX += velocityX * dt

        let ay = -stiffness * (stretchY - targetY) - damping * velocityY
        velocityY += ay * dt
        stretchY += velocityY * dt

        if overlay.isActive {
            renderOverlayStretch(x: stretchX, y: stretchY, liveDragging: false)
        } else {
            renderLocalTease(stretchX, y: stretchY)
        }

        let settledX = abs(stretchX - targetX) < 0.22 && abs(velocityX) < 0.9
        let settledY = abs(stretchY - targetY) < 0.22 && abs(velocityY) < 0.9
        let settledWhip = abs(whipX) < 0.3 && abs(whipY) < 0.3 && abs(whipVelX) < 1.2 && abs(whipVelY) < 1.2
        if settledX && settledY && settledWhip {
            stretchX = targetX
            stretchY = targetY
            velocityX = 0
            velocityY = 0
            whipX = 0
            whipY = 0
            whipVelX = 0
            whipVelY = 0
            stopPhysics()
            if overlay.isActive {
                headlineField.alphaValue = 1.0
                subtitleField.alphaValue = 1.0
                if !isExpandedState { textHaloBlur.alphaValue = 0.74 }
                for dot in dotLayers { dot.opacity = 1.0 }
                disengageOverlayStage()
            } else {
                renderLocalTease(stretchX, y: stretchY)
            }
        }
    }

    private func stopPhysics() {
        physicsTimer?.invalidate()
        physicsTimer = nil
    }
}
