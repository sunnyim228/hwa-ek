import SwiftUI
import AppKit
import QuartzCore

enum GumActionDirection: CaseIterable, Equatable {
    case desktopTidy // Up-Right: 1-sec Desktop folder tidy (Mint-Sky)
    case allClean    // Straight Right: All-in-one safe clean (Strawberry-Pink)
    case appSpeed    // Down-Right: Heavy background app speed boost (Violet-Amber)

    var gradientColors: [CGColor] {
        switch self {
        case .desktopTidy:
            return [
                NSColor(red: 0.10, green: 0.80, blue: 1.00, alpha: 1.0).cgColor,
                NSColor(red: 0.10, green: 0.85, blue: 0.62, alpha: 1.0).cgColor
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

    var targetYOffset: CGFloat {
        switch self {
        case .desktopTidy: return -34
        case .allClean: return 0
        case .appSpeed: return 34
        }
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
        case .desktopTidy: return lang.t("바탕화면 1초 폴더 정리!", "1-Sec Desktop Tidy!")
        case .allClean: return lang.t("찌꺼기 한 번에 홱! 청소!", "All-in-One Quick Clean!")
        case .appSpeed: return lang.t("무겁게 켜진 앱 정리!", "Close Heavy Apps!")
        }
    }
}

/// 120Hz Unconfined Open-Air 3-Way Glossy Bubblegum Slingshot!
/// - Zero box or trapped wall when collapsed: 햇님이 floats completely free!
/// - Crisp, undistorted 86pt 햇님이 with gentle playful jelly bounce/lean (never warps glasses/face!)
/// - Full-vividness, thick glossy candy bubblegum bridge (Mint-Sky / Strawberry-Pink / Violet-Amber)
///   with bright white specular glaze highlight & glittering 4-point sparkles stretching freely in open air!
struct NativeGumSliderView: NSViewRepresentable {
    let width: CGFloat
    var height: CGFloat = 76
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

/// Glossy pill target node rendered in Concept A's 3-way radial fan
private final class GlossyFanPillView: NSView {
    private let bgGrad = CAGradientLayer()
    private let sheenLayer = CAGradientLayer()
    private let iconView = NSImageView(frame: .zero)
    private let labelField = NSTextField(labelWithString: "")
    let direction: GumActionDirection

    override var isFlipped: Bool { true }

    init(direction: GumActionDirection) {
        self.direction = direction
        super.init(frame: NSRect(x: 0, y: 0, width: 86, height: 26))
        wantsLayer = true
        layer?.masksToBounds = false

        let scale = NSScreen.main?.backingScaleFactor ?? 2.0

        bgGrad.colors = direction.gradientColors
        bgGrad.startPoint = CGPoint(x: 0, y: 0)
        bgGrad.endPoint = CGPoint(x: 1, y: 1)
        bgGrad.cornerRadius = 13
        bgGrad.contentsScale = scale
        bgGrad.shadowColor = direction.primaryNSColor.cgColor
        bgGrad.shadowOpacity = 0.48
        bgGrad.shadowRadius = 10
        bgGrad.shadowOffset = CGSize(width: 0, height: -3)
        bgGrad.borderColor = NSColor.white.withAlphaComponent(0.72).cgColor
        bgGrad.borderWidth = 0.85
        layer?.addSublayer(bgGrad)

        sheenLayer.colors = [
            NSColor.white.withAlphaComponent(0.58).cgColor,
            NSColor.white.withAlphaComponent(0.0).cgColor
        ]
        sheenLayer.startPoint = CGPoint(x: 0.5, y: 0)
        sheenLayer.endPoint = CGPoint(x: 0.5, y: 0.65)
        sheenLayer.cornerRadius = 12
        sheenLayer.contentsScale = scale
        layer?.addSublayer(sheenLayer)

        if let sym = NSImage(systemSymbolName: direction.symbolName, accessibilityDescription: nil) {
            let cfg = NSImage.SymbolConfiguration(pointSize: 9.5, weight: .bold)
            iconView.image = sym.withSymbolConfiguration(cfg)
        }
        iconView.contentTintColor = .white
        addSubview(iconView)

        labelField.font = NSFont.systemFont(ofSize: 10.5, weight: .heavy)
        labelField.textColor = .white
        labelField.isEditable = false
        labelField.isSelectable = false
        labelField.drawsBackground = false
        labelField.isBezeled = false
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

        iconView.frame = NSRect(x: 9, y: (h - 12) * 0.5, width: 12, height: 12)
        labelField.frame = NSRect(x: 23, y: (h - 14) * 0.5, width: w - 28, height: 14)
    }
}

final class SunGumSliderNSView: NSView {
    var onSnapDirection: ((GumActionDirection) -> Void)?
    var onPoke: (() -> Void)?
    var onToggleDrawer: (() -> Void)?

    private var trackHeight: CGFloat = 76
    private var currentWidth: CGFloat = 320
    private let sunSize: CGFloat = 86   // Crisp, adorable, undistorted 햇님이!
    private let sunBaseX: CGFloat = 0
    private let rightButtonWidth: CGFloat = 26
    private let overflowPadX: CGFloat = 26
    private let overflowPadY: CGFloat = 66

    private var currentLanguage: AppLanguage = .ko
    private var activeDirection: GumActionDirection = .allClean
    private var baseMascotName: String = "hwaek_idle"
    private var displayedMascotName: String = ""
    private var defaultHeadline: String = ""
    private var defaultSubtitle: String = ""
    private var isExpandedState: Bool = false
    private var isBusyState: Bool = false

    // Soft floating whisper-blur ONLY behind the text when collapsed (zero hard box/border!)
    private let textHaloBlur = NSVisualEffectView(frame: .zero)
    private let textHaloTint = CALayer()

    // GPU Layers & Subviews
    private let sunAuraLayer = CAGradientLayer()
    private let bridgeGlowLayer = CALayer()
    private let bridgeGradientLayer = CAGradientLayer()
    private let bridgeMaskLayer = CAShapeLayer()
    private let bridgeSheenLayer = CAShapeLayer()
    private let fxHostLayer = CALayer()

    private let headlineField = NSTextField(labelWithString: "")
    private let subtitleField = NSTextField(labelWithString: "")
    private let dotLayers: [CALayer] = [CALayer(), CALayer(), CALayer()]
    private let chevronButton = NSButton(frame: .zero)

    private var fanPills: [GumActionDirection: GlossyFanPillView] = [:]
    private let sunView = NSImageView(frame: .zero)

    // Interaction state
    private enum DragMode { case none, sunGum, windowMove }
    private var dragMode: DragMode = .none
    private var didAutoSnap = false
    private var isHoveringSun = false
    private var startScreenX: CGFloat = 0
    private var startScreenY: CGFloat = 0
    private var maxMoved: CGFloat = 0
    private var lastHapticNotch: Int = 0
    private var lastSparkleTime: TimeInterval = 0

    // 120Hz Elastic Gum Spring & Suction Physics
    private var stretchX: CGFloat = 0
    private var stretchY: CGFloat = 0
    private var velocityX: CGFloat = 0
    private var velocityY: CGFloat = 0
    private var targetX: CGFloat = 0
    private var springTimer: Timer?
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

    private var maxSlide: CGFloat {
        max(142, currentWidth - sunSize - 10)
    }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupLayersAndViews()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupLayersAndViews()
    }

    deinit {
        springTimer?.invalidate()
        idleTeaseTimer?.invalidate()
        suctionTimer?.invalidate()
    }

    private func setupLayersAndViews() {
        wantsLayer = true
        layer?.masksToBounds = false
        let scale = NSScreen.main?.backingScaleFactor ?? 2.0

        // 0. Feather-soft translucent pill ONLY behind text when collapsed so text stays legible
        // while 햇님이 sits 100% FREE outside any box!
        textHaloBlur.material = .popover
        textHaloBlur.blendingMode = .behindWindow
        textHaloBlur.state = .active
        textHaloBlur.wantsLayer = true
        textHaloBlur.layer?.cornerRadius = 22
        textHaloBlur.layer?.masksToBounds = true
        textHaloBlur.layer?.zPosition = 0
        textHaloBlur.alphaValue = 0.72
        textHaloTint.backgroundColor = NSColor.windowBackgroundColor.withAlphaComponent(0.32).cgColor
        textHaloBlur.layer?.addSublayer(textHaloTint)
        addSubview(textHaloBlur)

        // 1. Soft Luminous Anchor Glow right behind 햇님이 (no trapped wall!)
        sunAuraLayer.type = .radial
        sunAuraLayer.startPoint = CGPoint(x: 0.5, y: 0.5)
        sunAuraLayer.endPoint = CGPoint(x: 1.0, y: 1.0)
        sunAuraLayer.contentsScale = scale
        sunAuraLayer.zPosition = 1
        applyAuraColors(for: .allClean, intensity: 0.28)
        layer?.addSublayer(sunAuraLayer)

        // 2. Clean Calm Center Status Readout
        headlineField.font = NSFont.systemFont(ofSize: 14.0, weight: .heavy)
        headlineField.textColor = .labelColor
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
        subtitleField.lineBreakMode = .byTruncatingTail
        subtitleField.isEditable = false
        subtitleField.isSelectable = false
        subtitleField.drawsBackground = false
        subtitleField.isBezeled = false
        subtitleField.wantsLayer = true
        subtitleField.layer?.zPosition = 2
        addSubview(subtitleField)

        // 3. Subtle 3-Color Glossy Resting Dots beside chevron
        let dotColors: [NSColor] = [
            GumActionDirection.desktopTidy.primaryNSColor,
            GumActionDirection.allClean.primaryNSColor,
            GumActionDirection.appSpeed.primaryNSColor
        ]
        for (idx, dot) in dotLayers.enumerated() {
            dot.backgroundColor = dotColors[idx].withAlphaComponent(0.88).cgColor
            dot.cornerRadius = 3.0
            dot.contentsScale = scale
            dot.shadowColor = dotColors[idx].cgColor
            dot.shadowOpacity = 0.45
            dot.shadowRadius = 3.5
            dot.shadowOffset = .zero
            dot.zPosition = 2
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

        // 5. FULL-VIVIDNESS Thick Glossy Bubblegum Bridge stretching freely out behind 햇님이!
        bridgeGlowLayer.masksToBounds = false
        bridgeGlowLayer.shadowOpacity = 0.56
        bridgeGlowLayer.shadowRadius = 13
        bridgeGlowLayer.shadowOffset = CGSize(width: 0, height: -2)
        bridgeGlowLayer.zPosition = 7
        layer?.addSublayer(bridgeGlowLayer)

        bridgeGradientLayer.startPoint = CGPoint(x: 0, y: 0.5)
        bridgeGradientLayer.endPoint = CGPoint(x: 1, y: 0.5)
        bridgeGradientLayer.mask = bridgeMaskLayer
        bridgeGradientLayer.contentsScale = scale
        bridgeMaskLayer.contentsScale = scale
        bridgeGlowLayer.addSublayer(bridgeGradientLayer)

        // Glossy white candy specular reflection ridge right on top of the stretched bubblegum!
        bridgeSheenLayer.fillColor = NSColor.clear.cgColor
        bridgeSheenLayer.strokeColor = NSColor.white.withAlphaComponent(0.86).cgColor
        bridgeSheenLayer.lineWidth = 3.4
        bridgeSheenLayer.lineCap = .round
        bridgeSheenLayer.shadowColor = NSColor.white.cgColor
        bridgeSheenLayer.shadowOpacity = 0.90
        bridgeSheenLayer.shadowRadius = 3.5
        bridgeSheenLayer.shadowOffset = .zero
        bridgeSheenLayer.contentsScale = scale
        bridgeSheenLayer.zPosition = 8
        layer?.addSublayer(bridgeSheenLayer)

        // 6. Concept A: 3-Way Glossy Radial Fan Target Pills
        for dir in GumActionDirection.allCases {
            let pill = GlossyFanPillView(direction: dir)
            pill.layer?.zPosition = 11
            pill.layer?.opacity = 0.0
            addSubview(pill)
            fanPills[dir] = pill
        }

        // 7. Sparkle & Vortex FX Layer
        fxHostLayer.contentsScale = scale
        fxHostLayer.masksToBounds = false
        fxHostLayer.zPosition = 13
        layer?.addSublayer(fxHostLayer)

        // 8. Crisp, Adorable, Undistorted 86pt 햇님이 Handle!
        sunView.imageScaling = .scaleProportionallyUpOrDown
        sunView.wantsLayer = true
        sunView.layer?.masksToBounds = false
        sunView.layer?.zPosition = 16
        sunView.layer?.shadowColor = NSColor.black.cgColor
        sunView.layer?.shadowOpacity = 0.24
        sunView.layer?.shadowRadius = 10
        sunView.layer?.shadowOffset = CGSize(width: 0, height: -5)
        addSubview(sunView)

        applyDirectionColors(.allClean)
        layoutSublayersAndViews()
        renderStretch(0, y: 0)
        startIdleGumTease()
    }

    @objc private func handleToggleClick() {
        onToggleDrawer?()
    }

    private func applyAuraColors(for dir: GumActionDirection, intensity: CGFloat) {
        let c = dir.primaryNSColor
        sunAuraLayer.colors = [
            c.withAlphaComponent(intensity).cgColor,
            c.withAlphaComponent(intensity * 0.35).cgColor,
            c.withAlphaComponent(0.0).cgColor
        ]
    }

    private func applyDirectionColors(_ dir: GumActionDirection) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        bridgeGradientLayer.colors = dir.gradientColors
        bridgeGlowLayer.shadowColor = dir.primaryNSColor.cgColor
        CATransaction.commit()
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
        let langChanged = currentLanguage != language
        currentWidth = width
        trackHeight = height
        currentLanguage = language
        baseMascotName = mascotImageName
        defaultHeadline = headline
        defaultSubtitle = subtitle
        isExpandedState = isExpanded
        isBusyState = isBusy

        // Hide the lightweight floating text halo when the full milky drawer glass is already open
        textHaloBlur.isHidden = isExpanded

        if langChanged {
            for (_, pill) in fanPills {
                pill.updateLanguage(language)
            }
        }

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
            renderStretch(stretchX, y: stretchY)
        }
    }

    private func setSunSprite(_ name: String) {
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

    private func layoutSublayersAndViews() {
        let w = currentWidth
        let h = trackHeight

        let overflowFrame = CGRect(
            x: -overflowPadX,
            y: -overflowPadY,
            width: w + overflowPadX * 2 + 44,
            height: h + overflowPadY * 2
        )

        // Text-only airy whisper halo starts right next to 햇님이 — 햇님이 floats 100% free!
        let haloX = sunBaseX + sunSize - 18
        let haloH: CGFloat = 46
        textHaloBlur.frame = NSRect(x: haloX, y: (h - haloH) * 0.5, width: w - haloX + 2, height: haloH)
        textHaloBlur.layer?.cornerRadius = haloH * 0.5

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        textHaloTint.frame = textHaloBlur.bounds
        sunAuraLayer.frame = CGRect(x: sunBaseX - 6, y: (h - 90) * 0.5, width: 98, height: 90)
        bridgeGlowLayer.frame = overflowFrame
        bridgeGradientLayer.frame = CGRect(origin: .zero, size: overflowFrame.size)
        bridgeSheenLayer.frame = overflowFrame
        fxHostLayer.frame = overflowFrame

        let dotX = w - rightButtonWidth - 14
        let midY = h * 0.5
        dotLayers[0].frame = CGRect(x: dotX, y: midY - 12, width: 6, height: 6)
        dotLayers[1].frame = CGRect(x: dotX + 2.5, y: midY - 3, width: 6, height: 6)
        dotLayers[2].frame = CGRect(x: dotX, y: midY + 6, width: 6, height: 6)
        CATransaction.commit()

        let textX = sunBaseX + sunSize + 6
        let textW = max(74, w - textX - rightButtonWidth - 22)
        headlineField.frame = NSRect(x: textX, y: h * 0.5 - 16, width: textW, height: 18)
        subtitleField.frame = NSRect(x: textX, y: h * 0.5 + 3, width: textW, height: 14)
        chevronButton.frame = NSRect(x: w - rightButtonWidth - 3, y: (h - 28) * 0.5, width: rightButtonWidth, height: 28)

        let pillW: CGFloat = 86
        let pillH: CGFloat = 26
        for dir in GumActionDirection.allCases {
            guard let pill = fanPills[dir] else { continue }
            let px = (dir == .allClean) ? (w - pillW + 12) : (w - pillW)
            let py = (h - pillH) * 0.5 + dir.targetYOffset
            pill.frame = NSRect(x: px, y: py, width: pillW, height: pillH)
        }

        // Crisp 86pt 햇님이 floating freely!
        sunView.frame = NSRect(x: sunBaseX, y: (h - sunSize) * 0.5 - 2.0, width: sunSize, height: sunSize)
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let existing = sunTrackingArea { removeTrackingArea(existing) }
        let area = NSTrackingArea(
            rect: NSRect(x: -6, y: -10, width: sunSize + 16, height: trackHeight + 20),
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
              !isHoveringSun,
              !isSuctionAnimating,
              !isBusyState else { return }

        animateSpring(to: 16.0, initialVelocityX: 66)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.52) { [weak self] in
            guard let self, self.dragMode == .none, !self.isHoveringSun, !self.isSuctionAnimating else { return }
            self.animateSpring(to: 0, initialVelocityX: -54)
        }
    }

    override func mouseEntered(with event: NSEvent) {
        guard dragMode == .none, !isSuctionAnimating else { return }
        isHoveringSun = true
        NSCursor.openHand.set()
        subtitleField.stringValue = currentLanguage.t("오른쪽으로 쭈욱— 당겨요", "Pull sun right like gum—")
        subtitleField.textColor = GumActionDirection.allClean.primaryNSColor
        if !isBusyState {
            animateSpring(to: 13.0, initialVelocityX: 56)
        }
    }

    override func mouseExited(with event: NSEvent) {
        guard dragMode == .none, !isSuctionAnimating else { return }
        isHoveringSun = false
        NSCursor.arrow.set()
        subtitleField.stringValue = defaultSubtitle
        subtitleField.textColor = .secondaryLabelColor
        animateSpring(to: 0, initialVelocityX: 0)
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        let local = convert(point, from: superview)
        if chevronButton.frame.contains(local) {
            return chevronButton
        }
        let hitBounds = bounds.insetBy(dx: -8, dy: -8)
        return hitBounds.contains(local) ? self : nil
    }

    // MARK: - 120Hz Direct GPU 3-Way Dragging

    private func pickDirection(stretch: CGFloat, yDrift: CGFloat) -> GumActionDirection {
        if stretch < 22 { return .allClean }
        if yDrift < -16 { return .desktopTidy }
        if yDrift > 16 { return .appSpeed }
        return .allClean
    }

    override func mouseDown(with event: NSEvent) {
        guard !isSuctionAnimating else { return }
        let local = convert(event.locationInWindow, from: nil)

        if local.x <= sunBaseX + sunSize + 14 {
            stopSpring()
            let pt = NSEvent.mouseLocation
            startScreenX = pt.x - stretchX
            startScreenY = pt.y + stretchY
            maxMoved = 0
            dragMode = .sunGum
            didAutoSnap = false
            lastHapticNotch = 0
            activeDirection = .allClean
            applyDirectionColors(.allClean)
            NSCursor.closedHand.set()
        } else {
            dragMode = .windowMove
            window?.performDrag(with: event)
            dragMode = .none
        }
    }

    override func mouseDragged(with event: NSEvent) {
        guard dragMode == .sunGum, !didAutoSnap, !isBusyState else { return }

        let pt = NSEvent.mouseLocation
        let dx = pt.x - startScreenX
        let dy = -(pt.y - startScreenY)
        maxMoved = max(maxMoved, hypot(dx, dy))

        let clampedX = max(0, min(maxSlide * 1.12, dx))
        let softY = max(-42, min(42, dy * 0.68))
        let rawProg = clampedX / maxSlide
        let chewy = min(1.06, pow(max(0, rawProg), 0.90))
        let displayStretch = chewy * maxSlide

        let newDir = pickDirection(stretch: displayStretch, yDrift: softY)
        if newDir != activeDirection {
            activeDirection = newDir
            applyDirectionColors(newDir)
            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
        }

        stretchX = displayStretch
        stretchY = softY
        renderStretch(displayStretch, y: softY, liveDragging: true)

        let notch = Int(min(1.0, chewy) * 5.0)
        if notch > lastHapticNotch && notch <= 4 {
            NSHapticFeedbackManager.defaultPerformer.perform(
                notch >= 3 ? .levelChange : .alignment,
                performanceTime: .now
            )
        }
        lastHapticNotch = notch

        // Glittering 4-point sparkles spawning along the stretched glossy gum!
        let now = CACurrentMediaTime()
        if chewy > 0.12 && now - lastSparkleTime > 0.052 {
            lastSparkleTime = now
            let ox = overflowPadX
            let oy = overflowPadY + trackHeight * 0.5
            let t = CGFloat.random(in: 0.22...0.95)
            let sx = ox + sunBaseX + 34 + displayStretch * t + CGFloat.random(in: -10...10)
            let sy = oy + softY * t + CGFloat.random(in: -16...16)
            let col = Bool.random() ? NSColor.white : activeDirection.sparkleNSColor
            spawnGlossySparkle(at: CGPoint(x: sx, y: sy), color: col, size: CGFloat.random(in: 7...13))
        }

        if chewy >= 0.88 {
            didAutoSnap = true
            dragMode = .none
            NSCursor.arrow.set()
            startPixarSuctionAndClean(direction: activeDirection)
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
            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
            NSSound(named: "Tink")?.play()
            playPokeSquish()
            onPoke?()
            return
        }

        let prog = stretchX / maxSlide
        if !isBusyState && prog >= 0.60 {
            startPixarSuctionAndClean(direction: activeDirection)
        } else {
            if prog > 0.14 {
                NSSound(named: "Tink")?.play()
                NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
            }
            hideAllFanPills()
            setSunSprite(baseMascotName)
            subtitleField.stringValue = defaultSubtitle
            subtitleField.textColor = .secondaryLabelColor
            activeDirection = .allClean
            applyDirectionColors(.allClean)
            animateSpring(to: 0, initialVelocityX: -180)
        }
    }

    private func hideAllFanPills() {
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.18
            for (_, pill) in fanPills {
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

        let ox = overflowPadX + sunBaseX + sunSize * 0.5
        let oy = overflowPadY + trackHeight * 0.5
        for _ in 0..<4 {
            spawnGlossySparkle(
                at: CGPoint(x: ox + CGFloat.random(in: -28...28), y: oy + CGFloat.random(in: -28...28)),
                color: .white,
                size: CGFloat.random(in: 7...11)
            )
        }
    }

    // MARK: - 120Hz Full-Vividness Glossy Bubblegum Bridge + Cute Undistorted 햇님이!

    private func renderStretch(_ stretch: CGFloat, y yDrift: CGFloat, liveDragging: Bool = false) {
        let clamped = max(0, stretch)
        let tension = min(1.0, clamped / maxSlide)
        let dir = activeDirection

        CATransaction.begin()
        CATransaction.setDisableActions(true)

        // 1. Thick, Juicy, Ultra-Glossy Bubblegum Bridge + White Candy Specular Ridge!
        if clamped > 3.5 {
            let (bodyPath, sheenPath) = makeGlossyGumPaths(stretch: clamped, yDrift: yDrift, tension: tension)
            bridgeMaskLayer.path = bodyPath
            bridgeGlowLayer.opacity = 1.0
            bridgeSheenLayer.path = sheenPath
            bridgeSheenLayer.opacity = Float(min(0.94, 0.42 + tension * 0.52))
        } else {
            bridgeMaskLayer.path = nil
            bridgeSheenLayer.path = nil
            bridgeGlowLayer.opacity = 0.0
            bridgeSheenLayer.opacity = 0.0
        }

        // 2. Dynamic Integrated Aura behind left anchor
        applyAuraColors(for: dir, intensity: 0.26 + tension * 0.38)

        // 3. Cute, Tasteful, UNDISTORTED Elastic Motion on 햇님이 (max ±12% squish — glasses stay round & adorable!)
        let gentleSquish = pow(tension, 0.9) * 0.12
        let reboundComp = stretch < 0 ? max(-0.14, stretch / 120.0) : 0.0
        let scaleX: CGFloat = 1.0 + gentleSquish + reboundComp
        let scaleY: CGFloat = 1.0 - gentleSquish * 0.72 - reboundComp * 0.85

        // Cute playful tilt following ↗ / → / ↘ + slight energetic tremble near snap!
        let leanAngle: CGFloat = (tension < 0.25)
            ? -(sin((tension / 0.25) * .pi) * 0.09)
            : ((tension - 0.25) / 0.75) * 0.13
        let dirAngle = atan2(yDrift, max(64, clamped + 40)) * 0.40
        let trembleY: CGFloat = (liveDragging && tension > 0.55)
            ? CGFloat(sin(CACurrentMediaTime() * 58.0)) * (tension - 0.55) * 3.0
            : 0

        let cx = sunSize * 0.5
        let cy = sunSize * 0.5
        var t = CATransform3DIdentity
        t = CATransform3DTranslate(t, clamped + cx, yDrift + trembleY + cy, 0)
        t = CATransform3DRotate(t, leanAngle + dirAngle, 0, 0, 1)
        t = CATransform3DScale(t, scaleX, scaleY, 1)
        t = CATransform3DTranslate(t, -cx, -cy, 0)
        sunView.layer?.transform = t
        sunView.layer?.opacity = 1.0

        // Glossy directional colored rim glow around 햇님이 as it glides!
        if tension > 0.05 {
            sunView.layer?.shadowColor = dir.primaryNSColor.cgColor
            sunView.layer?.shadowOpacity = Float(0.35 + tension * 0.45)
            sunView.layer?.shadowRadius = 10 + tension * 12
            sunView.layer?.shadowOffset = CGSize(width: 0, height: -2)
        } else {
            sunView.layer?.shadowColor = NSColor.black.cgColor
            sunView.layer?.shadowOpacity = 0.24
            sunView.layer?.shadowRadius = 10
            sunView.layer?.shadowOffset = CGSize(width: 0, height: -5)
        }

        // 4. Concept A: 3-Way Glossy Fan Target Pills pop out smoothly on pull!
        for targetDir in GumActionDirection.allCases {
            guard let pill = fanPills[targetDir] else { continue }
            if liveDragging && tension > 0.05 {
                let isSelected = (targetDir == dir)
                let reveal = min(1.0, (tension - 0.05) / 0.14)
                pill.layer?.opacity = Float(reveal * (isSelected ? 1.0 : 0.42))
                let pScale: CGFloat = isSelected ? (0.94 + reveal * 0.16) : (0.82 + reveal * 0.08)
                let pushX: CGFloat = isSelected ? 4.0 * reveal : 0.0
                let pcx = pill.bounds.width * 0.5
                let pcy = pill.bounds.height * 0.5
                var pt = CATransform3DIdentity
                pt = CATransform3DTranslate(pt, pushX + pcx, pcy, 0)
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

        // Smoothly fade center text & whisper halo so stretched gum shines completely unobstructed!
        let hintAlpha = max(0.0, 1.0 - tension * 1.65)
        headlineField.alphaValue = hintAlpha
        subtitleField.alphaValue = hintAlpha
        if !isExpandedState {
            textHaloBlur.alphaValue = 0.72 * hintAlpha
        }

        // 5. Live Facial Expression Progression while pulling!
        if liveDragging {
            if tension >= 0.62 {
                setSunSprite("hwaek_overloaded")
                subtitleField.stringValue = dir.pullingHint(for: currentLanguage)
                subtitleField.textColor = dir.primaryNSColor
            } else if tension >= 0.16 {
                setSunSprite("hwaek_vision")
                subtitleField.stringValue = dir.pullingHint(for: currentLanguage)
                subtitleField.textColor = dir.primaryNSColor
            } else {
                setSunSprite(baseMascotName)
            }
        }
    }

    private func makeGlossyGumPaths(stretch: CGFloat, yDrift: CGFloat, tension: CGFloat) -> (CGPath, CGPath) {
        let ox = overflowPadX
        let oy = overflowPadY
        let startY = oy + trackHeight * 0.5
        let endY = startY + yDrift
        let midY = (startY + endY) * 0.5

        let leftX: CGFloat = ox + sunBaseX + 32
        let rightX: CGFloat = ox + sunBaseX + stretch + sunSize * 0.50
        let midX = (leftX + rightX) * 0.5

        // Thick, juicy concave bubblegum silhouette!
        let baseR: CGFloat = 21.0
        let leftR: CGFloat = max(8.5, baseR - tension * 7.5)
        let rightR: CGFloat = max(13.5, baseR - tension * 2.5)
        let neck: CGFloat = max(4.2, 17.0 * (1.0 - tension * 0.76))

        let p = CGMutablePath()
        p.move(to: CGPoint(x: leftX, y: startY - leftR))
        p.addCurve(
            to: CGPoint(x: midX, y: midY - neck),
            control1: CGPoint(x: leftX + (midX - leftX) * 0.44, y: startY - leftR),
            control2: CGPoint(x: midX - (midX - leftX) * 0.35, y: midY - neck)
        )
        p.addCurve(
            to: CGPoint(x: rightX, y: endY - rightR),
            control1: CGPoint(x: midX + (rightX - midX) * 0.35, y: midY - neck),
            control2: CGPoint(x: rightX - (rightX - midX) * 0.44, y: endY - rightR)
        )
        p.addLine(to: CGPoint(x: rightX, y: endY + rightR))
        p.addCurve(
            to: CGPoint(x: midX, y: midY + neck),
            control1: CGPoint(x: rightX - (rightX - midX) * 0.44, y: endY + rightR),
            control2: CGPoint(x: midX + (rightX - midX) * 0.35, y: midY + neck)
        )
        p.addCurve(
            to: CGPoint(x: leftX, y: startY + leftR),
            control1: CGPoint(x: midX - (midX - leftX) * 0.35, y: midY + neck),
            control2: CGPoint(x: leftX + (midX - leftX) * 0.44, y: startY + leftR)
        )
        let k: CGFloat = 0.55228 * leftR
        p.addCurve(
            to: CGPoint(x: leftX - leftR, y: startY),
            control1: CGPoint(x: leftX - k, y: startY + leftR),
            control2: CGPoint(x: leftX - leftR, y: startY + k)
        )
        p.addCurve(
            to: CGPoint(x: leftX, y: startY - leftR),
            control1: CGPoint(x: leftX - leftR, y: startY - k),
            control2: CGPoint(x: leftX - k, y: startY - leftR)
        )
        p.closeSubpath()

        // Bright glossy white candy specular highlight curve riding smoothly along the upper gum edge!
        let sheen = CGMutablePath()
        sheen.move(to: CGPoint(x: leftX + 2, y: startY - leftR * 0.58))
        sheen.addQuadCurve(
            to: CGPoint(x: rightX - 12, y: endY - rightR * 0.52),
            control: CGPoint(x: midX, y: midY - neck * 0.65 - 2.0)
        )
        return (p, sheen)
    }

    // MARK: - Glossy 4-Point Sparkle Spawner

    private func spawnGlossySparkle(at pt: CGPoint, color: NSColor, size: CGFloat) {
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
        sc.values = [0.15, 1.15, 0.05]
        sc.keyTimes = [0, 0.35, 1.0]

        let rot = CABasicAnimation(keyPath: "transform.rotation.z")
        rot.fromValue = 0
        rot.toValue = Double.pi * 0.6

        let moveY = CABasicAnimation(keyPath: "position.y")
        moveY.fromValue = pt.y
        moveY.toValue = pt.y - CGFloat.random(in: 12...24)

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

    // MARK: - 120Hz Directional 4-Beat Pixar Suction ("엇?! -> 슈우우욱 쏙! -> 뿅!")

    private func startPixarSuctionAndClean(direction: GumActionDirection) {
        stopSpring()
        isSuctionAnimating = true
        suctionStartTime = CACurrentMediaTime()
        suctionOriginX = max(stretchX, maxSlide * 0.72)
        suctionOriginY = direction.targetYOffset
        suctionDirection = direction

        NSHapticFeedbackManager.defaultPerformer.perform(.levelChange, performanceTime: .now)
        NSSound(named: "Pop")?.play()

        hideAllFanPills()

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        bridgeMaskLayer.path = nil
        bridgeSheenLayer.path = nil
        bridgeGlowLayer.opacity = 0.0
        bridgeSheenLayer.opacity = 0.0
        CATransaction.commit()

        spawnVortexAndSparkleBurst(atStretchX: suctionOriginX, yOffset: suctionOriginY, dir: direction)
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

        CATransaction.begin()
        CATransaction.setDisableActions(true)

        if elapsed < 0.08 {
            // Beat 1: Surprised "엇?!" anticipation hop!
            let p = CGFloat(elapsed / 0.08)
            let hop = sin(p * .pi * 0.5)
            setSunSprite("hwaek_vision")
            var t = CATransform3DIdentity
            t = CATransform3DTranslate(t, suctionOriginX + cx, suctionOriginY - hop * 10.0 + cy, 0)
            t = CATransform3DRotate(t, -hop * 0.14, 0, 0, 1)
            t = CATransform3DScale(t, 1.0 - hop * 0.10, 1.0 + hop * 0.16, 1)
            t = CATransform3DTranslate(t, -cx, -cy, 0)
            sunView.layer?.transform = t
            sunView.layer?.opacity = 1.0
        } else if elapsed < 0.36 {
            // Beat 2: Curved spiral suction ("슈우우욱— 쏙!!")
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
            sunView.layer?.transform = t
            sunView.layer?.opacity = Float(p < 0.80 ? 1.0 : max(0.0, 1.0 - (p - 0.80) / 0.20))
        } else if elapsed < 0.44 {
            // Beat 3: Clean vanished beat
            sunView.layer?.opacity = 0.0
            headlineField.alphaValue = 1.0
            subtitleField.alphaValue = 1.0
            if !isExpandedState { textHaloBlur.alphaValue = 0.72 }
            for dot in dotLayers { dot.opacity = 1.0 }
            subtitleField.stringValue = defaultSubtitle
            subtitleField.textColor = .secondaryLabelColor
        } else if elapsed < 0.86 {
            // Beat 4: Volume-preserving cute jelly pop-out landing ("뿅!")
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
            sunView.layer?.transform = t
            sunView.layer?.opacity = Float(min(1.0, p * 5.0))
        } else {
            suctionTimer?.invalidate()
            suctionTimer = nil
            isSuctionAnimating = false
            stretchX = 0
            stretchY = 0
            velocityX = 0
            velocityY = 0
            activeDirection = .allClean
            applyDirectionColors(.allClean)
            applyAuraColors(for: .allClean, intensity: 0.28)
            sunView.layer?.transform = CATransform3DIdentity
            sunView.layer?.opacity = 1.0
            sunView.layer?.shadowColor = NSColor.black.cgColor
            sunView.layer?.shadowOpacity = 0.24
            sunView.layer?.shadowRadius = 10
            headlineField.alphaValue = 1.0
            subtitleField.alphaValue = 1.0
            if !isExpandedState { textHaloBlur.alphaValue = 0.72 }
            for dot in dotLayers { dot.opacity = 1.0 }
            setSunSprite(baseMascotName)
        }

        CATransaction.commit()
    }

    private func spawnVortexAndSparkleBurst(atStretchX sx: CGFloat, yOffset: CGFloat, dir: GumActionDirection) {
        let scale = window?.backingScaleFactor ?? 2.0
        let vx = overflowPadX + sunBaseX + sx + sunSize * 0.5 + 6
        let vy = overflowPadY + trackHeight * 0.5 + yOffset

        for idx in 0..<2 {
            let r: CGFloat = idx == 0 ? 34 : 22
            let ring = CAShapeLayer()
            ring.contentsScale = scale
            ring.fillColor = NSColor.clear.cgColor
            ring.strokeColor = (idx == 0 ? dir.primaryNSColor : NSColor.white).withAlphaComponent(0.88).cgColor
            ring.lineWidth = idx == 0 ? 2.8 : 2.0
            ring.path = CGPath(ellipseIn: CGRect(x: -r, y: -r, width: r * 2, height: r * 2), transform: nil)
            ring.position = CGPoint(x: vx, y: vy)
            fxHostLayer.addSublayer(ring)

            let sc = CABasicAnimation(keyPath: "transform.scale")
            sc.fromValue = 1.08
            sc.toValue = 0.04
            let op = CABasicAnimation(keyPath: "opacity")
            op.fromValue = 0.92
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

        for i in 0..<14 {
            let ang = (CGFloat(i) / 14.0) * .pi * 2.0 + CGFloat.random(in: -0.2...0.2)
            let dist = CGFloat.random(in: 16...46)
            let pt = CGPoint(x: vx + cos(ang) * dist, y: vy + sin(ang) * dist)
            let col = (i % 2 == 0) ? NSColor.white : dir.sparkleNSColor
            spawnGlossySparkle(at: pt, color: col, size: CGFloat.random(in: 8...14))
        }
    }

    // MARK: - 120Hz Elastic Gum Spring Rebound

    private func animateSpring(to newTarget: CGFloat, initialVelocityX: CGFloat) {
        targetX = newTarget
        if abs(initialVelocityX) > 0.1 {
            velocityX = initialVelocityX
        }
        guard springTimer == nil else { return }

        let timer = Timer(timeInterval: 1.0 / 120.0, repeats: true) { [weak self] _ in
            self?.stepSpring()
        }
        RunLoop.main.add(timer, forMode: .common)
        springTimer = timer
    }

    private func stepSpring() {
        let dt: CGFloat = 1.0 / 120.0
        let stiffness: CGFloat = 310.0
        let damping: CGFloat = 13.5 // Crisp elastic bubblegum bounce!

        let ax = -stiffness * (stretchX - targetX) - damping * velocityX
        velocityX += ax * dt
        stretchX += velocityX * dt
        stretchX = max(-18.0, stretchX)

        let ay = -stiffness * stretchY - damping * velocityY
        velocityY += ay * dt
        stretchY += velocityY * dt

        renderStretch(stretchX, y: stretchY, liveDragging: false)

        let settledX = abs(stretchX - targetX) < 0.18 && abs(velocityX) < 0.8
        let settledY = abs(stretchY) < 0.18 && abs(velocityY) < 0.8
        if settledX && settledY {
            stretchX = targetX
            stretchY = 0
            velocityX = 0
            velocityY = 0
            renderStretch(stretchX, y: 0, liveDragging: false)
            stopSpring()
        }
    }

    private func stopSpring() {
        springTimer?.invalidate()
        springTimer = nil
    }
}
