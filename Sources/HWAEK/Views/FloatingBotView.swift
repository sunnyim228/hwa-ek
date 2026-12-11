import SwiftUI
import AppKit
import UniformTypeIdentifiers

/// Ultra-clean Single-Object Floating UI:
/// 햇님이 ITSELF IS the stretchy bubblegum handle right inside ONE crystal-clear Apple Liquid-Glass bar!
struct FloatingBotView: View {
    @ObservedObject var vm: HwaekViewModel

    private var isExpanded: Bool {
        vm.isDrawerOpen || vm.showSettings
    }

    private var panelWidth: CGFloat {
        isExpanded ? 374 : 284
    }

    private var cardWidth: CGFloat {
        isExpanded ? 346 : 256
    }

    private var currentMood: BotMood {
        vm.effectiveMood
    }

    private var headlineText: String {
        let l = vm.language
        if currentMood == .hungry { return l.t("여기 놓아요", "Drop here") }
        if vm.safeJunkBytes > 0 { return ByteCountFormatter.hwaekString(vm.safeJunkBytes) }
        if vm.routineConfig.autoTidyDesktop && vm.looseDesktopCount > 0 {
            return l.t("바탕화면 \(vm.looseDesktopCount)개", "\(vm.looseDesktopCount) on Desktop")
        }
        return l.t("깨끗해요", "All Clean")
    }

    private var subtitleText: String {
        let l = vm.language
        if currentMood == .hungry { return l.t("잔여물까지 꿀꺽!", "Gobbles leftovers too!") }
        return vm.statusHeadline
    }

    var body: some View {
        VStack(spacing: 0) {
            // Subtle floating pop badge above the bar when cleanup completes
            if let popBadge = vm.floatingPopBadge {
                Text(popBadge)
                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(
                        Capsule(style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [ClayColors.bubblegumPink, ClayColors.peachGlow],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .shadow(color: ClayColors.bubblegumPink.opacity(0.30), radius: 8, y: 3)
                    )
                    .padding(.bottom, 8)
                    .transition(.asymmetric(
                        insertion: .scale(scale: 0.7).combined(with: .opacity),
                        removal: .opacity
                    ))
                    .allowsHitTesting(false)
            }

            // Collapsed: 100% UNCONFINED open-air floating 햇님이 (ZERO box, ZERO border!)
            // Expanded: Milky frosted glass wraps cleanly so list text is 100% readable over any background!
            VStack(spacing: 0) {
                NativeGumSliderView(
                    width: cardWidth - 14,
                    height: 152,
                    language: vm.language,
                    mascotImageName: currentMood.imageName,
                    headline: headlineText,
                    subtitle: subtitleText,
                    isExpanded: isExpanded,
                    isBusy: vm.isBusy,
                    onSnapDirection: { direction in
                        switch direction {
                        case .desktopTidy:
                            vm.tidyDesktopNow()
                        case .allClean:
                            vm.blastSafeJunk()
                        case .appSpeed:
                            vm.boostAppSpeedNow()
                        }
                    },
                    onPoke: {
                        vm.pokeForRandomAntic()
                    },
                    onToggleDrawer: {
                        vm.toggleDrawer()
                    }
                )
                .frame(width: cardWidth - 14, height: 152)
                .padding(.horizontal, 7)
                .padding(.vertical, 4)

                // Inline 1-Click Undo Strip
                if let undo = vm.latestUndo {
                    Button {
                        vm.performUndo()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "arrow.uturn.backward")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(ClayColors.sunGold)
                            Text(undo.label)
                                .font(.system(size: 10.5, weight: .bold, design: .rounded))
                                .foregroundStyle(ClayColors.textPrimary)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .background(
                            Capsule(style: .continuous)
                                .fill(Color(nsColor: .windowBackgroundColor).opacity(isExpanded ? 0.0 : 0.78))
                                .shadow(color: isExpanded ? .clear : Color.black.opacity(0.08), radius: 8, y: 3)
                        )
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .padding(.bottom, isExpanded ? 2 : 6)
                    .transition(.opacity)
                }

                // Seamless Expanded 2-Tab Body Inside Milky Frosted Glass!
                if isExpanded {
                    CardDeckDrawerView(vm: vm)
                        .transition(.opacity)
                }
            }
            .frame(width: cardWidth)
            .background(
                Group {
                    if isExpanded {
                        ZStack {
                            AppleFrostedBlur(cornerRadius: 28, material: .popover)
                            RoundedRectangle(cornerRadius: 28, style: .continuous)
                                .fill(Color(nsColor: .windowBackgroundColor).opacity(0.56))
                            RoundedRectangle(cornerRadius: 28, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [Color.white.opacity(0.36), Color.white.opacity(0.08)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                            RoundedRectangle(cornerRadius: 28, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.52), lineWidth: 0.75)
                        }
                        .shadow(color: Color.black.opacity(0.14), radius: 24, x: 0, y: 10)
                    } else {
                        // ZERO box or border when collapsed! Only a whisper-soft feather halo behind text for legibility
                        Color.clear
                    }
                }
            )
            .overlay(alignment: .topTrailing) {
                // Ultra-subtle hover-only pin & dismiss controls tucked cleanly outside the top-right corner
                HStack(spacing: 6) {
                    GlassMicroDot(
                        icon: vm.isPinned ? "pin.fill" : "pin",
                        active: vm.isPinned,
                        help: vm.language.t(vm.isPinned ? "고정 해제" : "화면에 고정", vm.isPinned ? "Unpin" : "Pin on top")
                    ) {
                        vm.isPinned.toggle()
                    }
                    GlassMicroDot(
                        icon: "xmark",
                        active: false,
                        help: vm.language.t("숨기기", "Hide")
                    ) {
                        vm.onDismissRequested?()
                    }
                }
                .offset(x: -6, y: isExpanded ? 10 : 4)
                .opacity(vm.isHoveringBot || vm.isPinned ? 0.85 : 0.0)
                .animation(.easeInOut(duration: 0.16), value: vm.isHoveringBot)
            }
            .onHover { hovering in
                vm.isHoveringBot = hovering
            }
            .onDrop(of: [.fileURL], isTargeted: $vm.isDropTargeted) { providers in
                handleFileDrop(providers: providers)
            }
        }
        .padding(.top, 12)
        .padding(.bottom, 14)
        .padding(.horizontal, 14)
        .frame(width: panelWidth)
        .background(Color.clear)
        .animation(.spring(response: 0.32, dampingFraction: 0.84), value: isExpanded)
        .animation(.spring(response: 0.28, dampingFraction: 0.80), value: vm.latestUndo)
        .animation(.spring(response: 0.28, dampingFraction: 0.78), value: vm.floatingPopBadge)
    }

    private func handleFileDrop(providers: [NSItemProvider]) -> Bool {
        let group = DispatchGroup()
        var urls: [URL] = []
        let lock = NSLock()

        for provider in providers where provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
            group.enter()
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                defer { group.leave() }
                if let data = item as? Data, let url = URL(dataRepresentation: data, relativeTo: nil) {
                    lock.lock(); urls.append(url); lock.unlock()
                } else if let url = item as? URL {
                    lock.lock(); urls.append(url); lock.unlock()
                }
            }
        }

        group.notify(queue: .main) {
            if !urls.isEmpty {
                vm.swallowDroppedFiles(urls)
            }
        }
        return !providers.isEmpty
    }
}

private struct GlassMicroDot: View {
    let icon: String
    let active: Bool
    let help: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 10.5, weight: .bold))
                .foregroundStyle(active ? ClayColors.bubblegumPink : ClayColors.textSecondary)
                .frame(width: 20, height: 20)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(help)
    }
}
