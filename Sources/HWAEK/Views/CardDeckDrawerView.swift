import SwiftUI
import AppKit

/// Clean 2-tab Apple Liquid-Glass drawer with live KR/EN switcher, in-app QuickLook preview (no Finder popup!),
/// paint-splat delete buttons, and full-width mint-sky desktop tidy gum slider!
struct CardDeckDrawerView: View {
    @ObservedObject var vm: HwaekViewModel

    private var fileItems: [CleanableItem] {
        vm.deckItems(for: vm.activeTab)
    }

    private var l: AppLanguage { vm.language }

    var body: some View {
        VStack(spacing: 0) {
            // Ultra-responsive 120Hz Stretchy Marshmallow Tab Slider ("큰 파일" <-> "무거운 앱") + Live EN/한 + ⚙
            HStack(spacing: 6) {
                NativeJellyTabSlider(
                    leftTitle: DrawerTab.files.title(for: l),
                    leftCount: vm.badgeCount(for: .files),
                    rightTitle: DrawerTab.apps.title(for: l),
                    rightCount: vm.badgeCount(for: .apps),
                    selectedIndex: vm.activeTab == .files ? 0 : 1,
                    isDimmed: vm.showSettings,
                    onSelect: { idx in
                        vm.selectTab(idx == 0 ? .files : .apps)
                    }
                )
                .frame(height: 32)

                // 1-Click Live KR / EN Language Switcher!
                Button {
                    vm.toggleLanguage()
                } label: {
                    Text(l.toggleBadge)
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .foregroundStyle(ClayColors.textSecondary)
                        .frame(width: 28, height: 28)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(ClayColors.clayWell)
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(l.t("영어로 전환 (Switch to English)", "한국어로 전환 (Switch to Korean)"))

                Button {
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.82)) {
                        vm.toggleSettings()
                    }
                } label: {
                    Image(systemName: vm.showSettings ? "xmark" : "gearshape")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(vm.showSettings ? ClayColors.textPrimary : ClayColors.textSecondary)
                        .frame(width: 28, height: 28)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(l.t("설정 · 모닝 알람 · 배터리", "Settings · Morning Alarm · Battery"))
            }
            .padding(.horizontal, 12)
            .padding(.top, 8)
            .padding(.bottom, 6)

            // Main unified content area
            if vm.showSettings {
                SettingsCardView(vm: vm)
            } else {
                // 1-Line Permission Warning Banner (only shown if macOS blocked a folder)
                if vm.hasPermissionWarning {
                    HStack(spacing: 6) {
                        Image(systemName: "lock.shield")
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(ClayColors.sunGold)
                        Text(l.t("일부 폴더 접근 권한이 필요해요", "Folder access needed for full scan"))
                            .font(.system(size: 10, weight: .semibold, design: .rounded))
                            .foregroundStyle(ClayColors.textPrimary)
                            .lineLimit(1)
                        Spacer()
                        Button(l.t("권한 열기", "Allow")) {
                            vm.openFullDiskAccessSettings()
                        }
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(ClayColors.bubblegumPink)
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .fill(ClayColors.sunGold.opacity(0.14))
                    )
                    .padding(.horizontal, 12)
                    .padding(.bottom, 6)
                }

                // Transparent 1-Pull CleanMyMac Preview Strip (inspect or uncheck anything before pulling 햇님이!)
                if !vm.safeJunkItems.isEmpty {
                    VStack(spacing: 0) {
                        Button {
                            vm.toggleSafeJunkPreview()
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "sparkles")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(ClayColors.bubblegumPink)
                                Text(l.t(
                                    "홱! 대상 \(vm.selectedSafeJunkItems.count)개 · \(ByteCountFormatter.hwaekString(vm.safeJunkBytes))",
                                    "1-Pull Queue: \(vm.selectedSafeJunkItems.count) · \(ByteCountFormatter.hwaekString(vm.safeJunkBytes))"
                                ))
                                .font(.system(size: 10.5, weight: .bold, design: .rounded))
                                .foregroundStyle(ClayColors.textPrimary)
                                Spacer()
                                Text(l.t(vm.showSafeJunkPreview ? "접기" : "목록 보기", vm.showSafeJunkPreview ? "Hide" : "Review"))
                                    .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                                    .foregroundStyle(ClayColors.textSecondary)
                                Image(systemName: vm.showSafeJunkPreview ? "chevron.up" : "chevron.down")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundStyle(ClayColors.textSecondary)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6.5)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        if vm.showSafeJunkPreview {
                            ScrollView(.vertical, showsIndicators: false) {
                                VStack(spacing: 4) {
                                    ForEach(vm.safeJunkItems) { safeItem in
                                        Button {
                                            vm.toggleItem(safeItem)
                                        } label: {
                                            HStack(spacing: 7) {
                                                Image(systemName: safeItem.isSelected ? "checkmark.circle.fill" : "circle")
                                                    .font(.system(size: 12, weight: .semibold))
                                                    .foregroundStyle(safeItem.isSelected ? ClayColors.bubblegumPink : ClayColors.textSecondary.opacity(0.6))
                                                VStack(alignment: .leading, spacing: 1) {
                                                    Text(safeItem.displayName(for: l))
                                                        .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                                                        .foregroundStyle(ClayColors.textPrimary)
                                                        .lineLimit(1)
                                                        .truncationMode(.middle)
                                                    Text(safeItem.displaySubtitle(for: l))
                                                        .font(.system(size: 9, weight: .medium, design: .rounded))
                                                        .foregroundStyle(ClayColors.textSecondary)
                                                        .lineLimit(1)
                                                }
                                                Spacer(minLength: 4)
                                                Text(ByteCountFormatter.hwaekString(safeItem.sizeBytes))
                                                    .font(.system(size: 9.5, weight: .bold, design: .rounded))
                                                    .foregroundStyle(ClayColors.sunGold)
                                            }
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4.5)
                                            .contentShape(Rectangle())
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(.bottom, 6)
                            }
                            .frame(maxHeight: 136)
                            .transition(.opacity)
                        }
                    }
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(ClayColors.clayCard)
                    )
                    .padding(.horizontal, 12)
                    .padding(.bottom, 6)
                }

                if vm.activeTab == .apps {
                    HeavyAppsView(vm: vm)
                } else if fileItems.isEmpty {
                    UnifiedEmptyState(vm: vm)
                } else {
                    let visibleFiles = vm.showAllInTab ? fileItems : Array(fileItems.prefix(15))
                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(spacing: 6) {
                            ForEach(visibleFiles) { item in
                                UnifiedFileRow(
                                    vm: vm,
                                    item: item,
                                    isPreviewExpanded: vm.expandedPreviewItemID == item.id
                                )
                                .transition(.asymmetric(
                                    insertion: .opacity,
                                    removal: .move(edge: .leading).combined(with: .opacity)
                                ))
                                .onAppear {
                                    vm.loadLargePreviewIfNeeded(for: item)
                                }
                            }

                            if fileItems.count > 15 && !vm.showAllInTab {
                                Button {
                                    withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                                        vm.showAllInTab = true
                                    }
                                } label: {
                                    Text(l.t("나머지 \(fileItems.count - 15)개 더 보기", "Show \(fileItems.count - 15) more"))
                                        .font(.system(size: 10.5, weight: .bold, design: .rounded))
                                        .foregroundStyle(ClayColors.textSecondary)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 7)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                    }
                    .frame(maxHeight: vm.expandedPreviewItemID == nil ? 228 : 292)
                }
            }

            // Whisper-quiet 1-line Apple status footer (SF Symbol battery, zero stock emojis!)
            if !vm.showSettings {
                HStack(spacing: 8) {
                    Text(l.t("여유 \(ByteCountFormatter.hwaekString(vm.disk.availableBytes))", "Free \(ByteCountFormatter.hwaekString(vm.disk.availableBytes))"))
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundStyle(ClayColors.textSecondary)

                    Spacer()

                    HStack(spacing: 4) {
                        Image(systemName: vm.battery.symbolName)
                            .font(.system(size: 9.5, weight: .bold))
                        Text(vm.battery.shortLabel(for: l))
                            .font(.system(size: 10, weight: .semibold, design: .rounded))
                    }
                    .foregroundStyle(vm.battery.isWarmOrOvercharged ? ClayColors.coralAlert : ClayColors.textSecondary)
                }
                .padding(.horizontal, 14)
                .padding(.top, 4)
                .padding(.bottom, 10)
            }
        }
    }
}

private struct UnifiedFileRow: View {
    @ObservedObject var vm: HwaekViewModel
    let item: CleanableItem
    let isPreviewExpanded: Bool

    private var l: AppLanguage { vm.language }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 9) {
                // Crisp thumbnail or native icon
                Group {
                    if let thumb = vm.largeThumbCache[item.url] {
                        Image(nsImage: thumb)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: 32, height: 32)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    } else {
                        Image(nsImage: NSWorkspace.shared.icon(forFile: item.url.path))
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 28, height: 28)
                            .frame(width: 32, height: 32)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(ClayColors.clayWell)
                            )
                    }
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(item.displayName(for: l))
                        .font(.system(size: 11.5, weight: .bold, design: .rounded))
                        .foregroundStyle(ClayColors.textPrimary)
                        .lineLimit(1)
                        .truncationMode(.middle)

                    HStack(spacing: 4) {
                        Text(ByteCountFormatter.hwaekString(item.sizeBytes))
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .foregroundStyle(ClayColors.sunGold)
                        Text("·")
                            .font(.system(size: 10))
                            .foregroundStyle(ClayColors.textSecondary.opacity(0.6))
                        Text(item.displaySubtitle(for: l))
                            .font(.system(size: 10, weight: .medium, design: .rounded))
                            .foregroundStyle(ClayColors.textSecondary)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 2)

                if !isPreviewExpanded {
                    Button {
                        vm.ignoreItem(item)
                    } label: {
                        Image(systemName: "eye.slash")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(ClayColors.textSecondary.opacity(0.75))
                            .frame(width: 20, height: 20)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help(l.t("이 파일은 앞으로 숨기기", "Hide this file permanently"))

                    Button {
                        vm.swipeDiscardCard(item)
                    } label: {
                        Text(l.t("비우기", "Pop"))
                            .font(.system(size: 10.5, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 5)
                    }
                    .buttonStyle(BubblegumClayButtonStyle(isEmphasized: true))
                    .disabled(vm.isBusy)
                    .help(l.t("클릭하면 부드럽게 휴지통으로 비워요", "Smoothly move to Trash"))
                } else {
                    Image(systemName: "chevron.up")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(ClayColors.textSecondary)
                        .frame(width: 20, height: 20)
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                vm.togglePreview(for: item)
            }

            // Inline In-App QuickLook Preview! (No Finder popup!)
            if isPreviewExpanded {
                VStack(spacing: 8) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(ClayColors.clayWell.opacity(0.75))

                        if let bigThumb = vm.largeThumbCache[item.url] {
                            Image(nsImage: bigThumb)
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(maxWidth: .infinity, maxHeight: 132)
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .padding(4)
                        } else {
                            VStack(spacing: 6) {
                                Image(nsImage: NSWorkspace.shared.icon(forFile: item.url.path))
                                    .resizable()
                                    .aspectRatio(contentMode: .fit)
                                    .frame(width: 56, height: 56)
                                Text(item.url.pathExtension.uppercased().isEmpty ? "FILE" : item.url.pathExtension.uppercased())
                                    .font(.system(size: 10, weight: .bold, design: .rounded))
                                    .foregroundStyle(ClayColors.textSecondary)
                            }
                            .padding(.vertical, 16)
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: 108, maxHeight: 140)
                    .onTapGesture {
                        vm.togglePreview(for: item)
                    }

                    // Compact folder path + inline quick actions
                    HStack(spacing: 8) {
                        Text(item.url.deletingLastPathComponent().lastPathComponent + "/" + item.name)
                            .font(.system(size: 9.5, weight: .medium, design: .rounded))
                            .foregroundStyle(ClayColors.textSecondary)
                            .lineLimit(1)
                            .truncationMode(.middle)

                        Spacer(minLength: 2)

                        Button {
                            vm.revealInFinder(item.url)
                        } label: {
                            Image(systemName: "arrow.up.right.square")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(ClayColors.textSecondary)
                        }
                        .buttonStyle(.plain)
                        .help(l.t("Finder에서 위치 열기", "Reveal in Finder"))

                        Button {
                            vm.ignoreItem(item)
                        } label: {
                            Text(l.t("숨기기", "Hide"))
                                .font(.system(size: 10, weight: .bold, design: .rounded))
                                .foregroundStyle(ClayColors.textSecondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(ClayColors.clayWell))
                        }
                        .buttonStyle(.plain)

                        Button {
                            vm.swipeDiscardCard(item)
                        } label: {
                            Text(l.t("비우기", "Pop"))
                                .font(.system(size: 10.5, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 5)
                        }
                        .buttonStyle(BubblegumClayButtonStyle(isEmphasized: true))
                        .disabled(vm.isBusy)
                    }
                }
                .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .top)))
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .fill(isPreviewExpanded ? ClayColors.clayCard.opacity(1.35) : ClayColors.clayCard)
        )
        .help(l.t("클릭하면 앱 안에서 바로 미리보기", "Click to quick-preview right inside hwa-EK!"))
    }
}

private struct UnifiedEmptyState: View {
    @ObservedObject var vm: HwaekViewModel
    private var l: AppLanguage { vm.language }

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(ClayColors.mintGlass)
            Text(l.t("정리할 대용량·오래된 파일이 없어요", "No large or old clutter found"))
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(ClayColors.textPrimary)
            Text(l.t("10MB 이상 큰 파일이나 오래된 파일만 골라 보여줘요", "Only shows 10MB+ space hogs or old unused files"))
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundStyle(ClayColors.textSecondary)

            if !vm.skippedItemIDs.isEmpty {
                Button {
                    vm.skippedItemIDs.removeAll()
                } label: {
                    Text(l.t("넘긴 항목 다시 보기", "Show skipped items"))
                        .font(.system(size: 10.5, weight: .bold, design: .rounded))
                        .foregroundStyle(ClayColors.bubblegumPink)
                        .padding(.top, 2)
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 22)
        .padding(.horizontal, 14)
    }
}

/// 120Hz Native AppKit Stretchy Marshmallow Tab Slider ("큰 파일" <-> "무거운 앱")
/// - Grab & slide left/right like chewy marshmallow (thumb dynamically stretches as it slides!)
/// - Or simply tap either half — 100% full-area hit-testing with zero missed clicks!
struct NativeJellyTabSlider: NSViewRepresentable {
    let leftTitle: String
    let leftCount: Int
    let rightTitle: String
    let rightCount: Int
    let selectedIndex: Int // 0 = left, 1 = right
    let isDimmed: Bool
    let onSelect: (Int) -> Void

    func makeNSView(context: Context) -> JellyTabSliderNSView {
        let v = JellyTabSliderNSView(frame: .zero)
        v.onSelect = onSelect
        v.apply(
            leftTitle: leftTitle,
            leftCount: leftCount,
            rightTitle: rightTitle,
            rightCount: rightCount,
            selectedIndex: selectedIndex,
            isDimmed: isDimmed
        )
        return v
    }

    func updateNSView(_ nsView: JellyTabSliderNSView, context: Context) {
        nsView.onSelect = onSelect
        nsView.apply(
            leftTitle: leftTitle,
            leftCount: leftCount,
            rightTitle: rightTitle,
            rightCount: rightCount,
            selectedIndex: selectedIndex,
            isDimmed: isDimmed
        )
    }
}

final class JellyTabSliderNSView: NSView {
    var onSelect: ((Int) -> Void)?

    private let trackLayer = CALayer()
    private let thumbLayer = CALayer()
    private let thumbSheenLayer = CAGradientLayer()
    private let leftLabel = NSTextField(labelWithString: "")
    private let rightLabel = NSTextField(labelWithString: "")

    private var leftTitle = ""
    private var leftCount = 0
    private var rightTitle = ""
    private var rightCount = 0
    private var selectedIndex = 0
    private var isDimmed = false

    // 120Hz Marshmallow Thumb Physics (pos in 0.0...1.0)
    private var thumbPos: CGFloat = 0.0
    private var thumbVel: CGFloat = 0.0
    private var targetPos: CGFloat = 0.0
    private var springTimer: Timer?

    private var isDragging = false
    private var dragStartX: CGFloat = 0
    private var dragStartPos: CGFloat = 0
    private var maxDragDelta: CGFloat = 0
    private var lastCrossedIdx: Int = 0

    override var isFlipped: Bool { true }
    override var mouseDownCanMoveWindow: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    deinit {
        springTimer?.invalidate()
    }

    private func setup() {
        wantsLayer = true
        layer?.masksToBounds = false
        let scale = NSScreen.main?.backingScaleFactor ?? 2.0

        trackLayer.backgroundColor = NSColor.labelColor.withAlphaComponent(0.07).cgColor
        trackLayer.contentsScale = scale
        layer?.addSublayer(trackLayer)

        thumbLayer.backgroundColor = NSColor.windowBackgroundColor.withAlphaComponent(0.92).cgColor
        thumbLayer.borderColor = NSColor.white.withAlphaComponent(0.85).cgColor
        thumbLayer.borderWidth = 0.8
        thumbLayer.shadowColor = NSColor.black.cgColor
        thumbLayer.shadowOpacity = 0.09
        thumbLayer.shadowRadius = 4.5
        thumbLayer.shadowOffset = CGSize(width: 0, height: -1.5)
        thumbLayer.contentsScale = scale
        thumbLayer.masksToBounds = false
        layer?.addSublayer(thumbLayer)

        thumbSheenLayer.colors = [
            NSColor.white.withAlphaComponent(0.55).cgColor,
            NSColor.white.withAlphaComponent(0.0).cgColor
        ]
        thumbSheenLayer.startPoint = CGPoint(x: 0.5, y: 0)
        thumbSheenLayer.endPoint = CGPoint(x: 0.5, y: 0.6)
        thumbSheenLayer.contentsScale = scale
        thumbLayer.addSublayer(thumbSheenLayer)

        for field in [leftLabel, rightLabel] {
            field.alignment = .center
            field.isEditable = false
            field.isSelectable = false
            field.drawsBackground = false
            field.isBezeled = false
            field.lineBreakMode = .byTruncatingTail
            addSubview(field)
        }
    }

    func apply(
        leftTitle: String,
        leftCount: Int,
        rightTitle: String,
        rightCount: Int,
        selectedIndex: Int,
        isDimmed: Bool
    ) {
        self.leftTitle = leftTitle
        self.leftCount = leftCount
        self.rightTitle = rightTitle
        self.rightCount = rightCount
        self.isDimmed = isDimmed

        if self.selectedIndex != selectedIndex && !isDragging {
            self.selectedIndex = selectedIndex
            animateThumb(to: CGFloat(selectedIndex), impulse: selectedIndex == 1 ? 3.2 : -3.2)
        } else {
            self.selectedIndex = selectedIndex
            if !isDragging && springTimer == nil {
                thumbPos = CGFloat(selectedIndex)
            }
        }
        updateLabels()
        renderThumb()
    }

    private func makeTabAttributed(title: String, count: Int, isActive: Bool) -> NSAttributedString {
        let str = NSMutableAttributedString(
            string: title,
            attributes: [
                .font: NSFont.systemFont(ofSize: 11.5, weight: isActive ? .bold : .medium),
                .foregroundColor: isActive ? NSColor.labelColor : NSColor.secondaryLabelColor
            ]
        )
        if count > 0 {
            let pink = NSColor(red: 1.00, green: 0.32, blue: 0.56, alpha: 1.0)
            let badgeColor = isActive ? pink : NSColor.secondaryLabelColor.withAlphaComponent(0.85)
            str.append(NSAttributedString(
                string: " \(count)",
                attributes: [
                    .font: NSFont.systemFont(ofSize: 10.0, weight: .heavy),
                    .foregroundColor: badgeColor
                ]
            ))
        }
        return str
    }

    private func updateLabels() {
        let activeIdx = isDragging ? (thumbPos >= 0.5 ? 1 : 0) : selectedIndex
        leftLabel.attributedStringValue = makeTabAttributed(
            title: leftTitle, count: leftCount, isActive: !isDimmed && activeIdx == 0
        )
        rightLabel.attributedStringValue = makeTabAttributed(
            title: rightTitle, count: rightCount, isActive: !isDimmed && activeIdx == 1
        )
    }

    override func layout() {
        super.layout()
        let w = bounds.width
        let h = bounds.height
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        trackLayer.frame = bounds
        trackLayer.cornerRadius = h * 0.5
        CATransaction.commit()

        let halfW = w * 0.5
        leftLabel.frame = NSRect(x: 4, y: (h - 15) * 0.5, width: halfW - 6, height: 15)
        rightLabel.frame = NSRect(x: halfW + 2, y: (h - 15) * 0.5, width: halfW - 6, height: 15)
        renderThumb()
    }

    private func renderThumb() {
        let w = bounds.width
        let h = bounds.height
        guard w > 10, h > 6 else { return }

        let pad: CGFloat = 3.0
        let baseThumbW = (w - pad * 2) * 0.5
        let travel = w - pad * 2 - baseThumbW

        // Marshmallow stretch! Thumb stretches horizontally when sliding fast or passing center!
        let midFactor = sin(min(1.0, max(0.0, thumbPos)) * .pi)
        let velStretch = min(14.0, abs(thumbVel) * 2.2)
        let extraW = (isDragging ? midFactor * 14.0 : 0.0) + velStretch
        let thumbW = min(w - pad * 2, baseThumbW + extraW)
        let thumbH = max(h - pad * 2 - min(2.4, extraW * 0.14), 16)

        let centerRestingX = pad + baseThumbW * 0.5 + min(1.04, max(-0.04, thumbPos)) * travel
        let clampedX = max(pad, min(w - pad - thumbW, centerRestingX - thumbW * 0.5))

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        thumbLayer.opacity = isDimmed ? 0.32 : 1.0
        thumbLayer.frame = CGRect(x: clampedX, y: (h - thumbH) * 0.5, width: thumbW, height: thumbH)
        thumbLayer.cornerRadius = thumbH * 0.5
        thumbSheenLayer.frame = CGRect(x: 2, y: 1, width: thumbW - 4, height: thumbH * 0.52)
        thumbSheenLayer.cornerRadius = thumbH * 0.45
        CATransaction.commit()
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        let local = convert(point, from: superview)
        return bounds.insetBy(dx: -2, dy: -2).contains(local) ? self : nil
    }

    override func mouseDown(with event: NSEvent) {
        springTimer?.invalidate()
        springTimer = nil
        let local = convert(event.locationInWindow, from: nil)
        isDragging = true
        dragStartX = local.x
        dragStartPos = thumbPos
        maxDragDelta = 0
        lastCrossedIdx = thumbPos >= 0.5 ? 1 : 0
        NSCursor.closedHand.set()
    }

    override func mouseDragged(with event: NSEvent) {
        guard isDragging else { return }
        let local = convert(event.locationInWindow, from: nil)
        let dx = local.x - dragStartX
        maxDragDelta = max(maxDragDelta, abs(dx))

        let halfW = max(20, bounds.width * 0.5)
        let raw = dragStartPos + dx / halfW
        let clamped = max(-0.06, min(1.06, raw))
        thumbVel = (clamped - thumbPos) * 24.0
        thumbPos = clamped

        let crossed = clamped >= 0.5 ? 1 : 0
        if crossed != lastCrossedIdx {
            lastCrossedIdx = crossed
            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
            updateLabels()
        }
        renderThumb()
    }

    override func mouseUp(with event: NSEvent) {
        guard isDragging else { return }
        isDragging = false
        NSCursor.arrow.set()
        let local = convert(event.locationInWindow, from: nil)

        let chosen: Int
        if maxDragDelta < 6.0 {
            // Effortless full-area click anywhere on left or right half!
            chosen = local.x >= bounds.width * 0.5 ? 1 : 0
        } else {
            chosen = thumbPos >= 0.5 ? 1 : 0
        }

        let changed = (chosen != selectedIndex) || isDimmed
        selectedIndex = chosen
        animateThumb(to: CGFloat(chosen), impulse: chosen == 1 ? 3.5 : -3.5)
        updateLabels()

        if changed {
            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
            NSSound(named: "Tink")?.play()
            onSelect?(chosen)
        }
    }

    private func animateThumb(to newTarget: CGFloat, impulse: CGFloat) {
        targetPos = newTarget
        thumbVel += impulse
        guard springTimer == nil else { return }
        let timer = Timer(timeInterval: 1.0 / 120.0, repeats: true) { [weak self] _ in
            self?.stepSpring()
        }
        RunLoop.main.add(timer, forMode: .common)
        springTimer = timer
    }

    private func stepSpring() {
        let dt: CGFloat = 1.0 / 120.0
        let stiffness: CGFloat = 340.0
        let damping: CGFloat = 20.0
        let acc = -stiffness * (thumbPos - targetPos) - damping * thumbVel
        thumbVel += acc * dt
        thumbPos += thumbVel * dt
        renderThumb()

        if abs(thumbPos - targetPos) < 0.002 && abs(thumbVel) < 0.02 {
            thumbPos = targetPos
            thumbVel = 0
            renderThumb()
            springTimer?.invalidate()
            springTimer = nil
        }
    }
}
