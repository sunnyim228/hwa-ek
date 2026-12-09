import SwiftUI
import AppKit

/// Calm, decluttered Apps & Speed section with live KR/EN support & paint-splat buttons!
struct HeavyAppsView: View {
    @ObservedObject var vm: HwaekViewModel

    private var l: AppLanguage { vm.language }

    private var maxMem: Int64 {
        max(vm.heavyApps.first?.memoryBytes ?? 1, 1)
    }

    private var topRunning: [RunningAppInfo] {
        Array(vm.heavyApps.prefix(3))
    }

    private var topUnused: [CleanableItem] {
        Array(vm.items(for: CleanupCategory.apps).prefix(5))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 4) {
                Button {
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.82)) {
                        vm.showUnusedAppsSegment = false
                    }
                } label: {
                    Text(l.t("지금 켜진 앱", "Running Now"))
                        .font(.system(size: 10.5, weight: !vm.showUnusedAppsSegment ? .bold : .medium, design: .rounded))
                        .foregroundStyle(!vm.showUnusedAppsSegment ? ClayColors.textPrimary : ClayColors.textSecondary)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(!vm.showUnusedAppsSegment ? ClayColors.clayCard : Color.clear))
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)

                Button {
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.82)) {
                        vm.showUnusedAppsSegment = true
                    }
                } label: {
                    Text(l.t("오래 안 쓴 앱", "Unused 30d+"))
                        .font(.system(size: 10.5, weight: vm.showUnusedAppsSegment ? .bold : .medium, design: .rounded))
                        .foregroundStyle(vm.showUnusedAppsSegment ? ClayColors.textPrimary : ClayColors.textSecondary)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(vm.showUnusedAppsSegment ? ClayColors.clayCard : Color.clear))
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)

                Spacer()

                Button {
                    vm.refreshHeavyAndBatteryAsync()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(ClayColors.textSecondary)
                }
                .buttonStyle(.plain)
                .help(l.t("새로고침", "Refresh"))
            }

            if !vm.showUnusedAppsSegment {
                if topRunning.isEmpty {
                    Text(l.t("지금 맥북을 무겁게 하는 앱이 없어요", "No heavy apps slowing your Mac down"))
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(ClayColors.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                } else {
                    VStack(spacing: 6) {
                        ForEach(topRunning) { app in
                            HStack(spacing: 9) {
                                if let icon = app.icon {
                                    Image(nsImage: icon)
                                        .resizable()
                                        .frame(width: 26, height: 26)
                                }
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(app.name)
                                            .font(.system(size: 11.5, weight: .bold, design: .rounded))
                                            .foregroundStyle(ClayColors.textPrimary)
                                            .lineLimit(1)
                                        Spacer()
                                        Text(ByteCountFormatter.hwaekString(app.memoryBytes))
                                            .font(.system(size: 10, weight: .bold, design: .rounded))
                                            .foregroundStyle(ClayColors.sunGold)
                                    }
                                    GeometryReader { geo in
                                        let ratio = min(1.0, max(0.08, Double(app.memoryBytes) / Double(maxMem)))
                                        ZStack(alignment: .leading) {
                                            Capsule().fill(ClayColors.clayWell)
                                            Capsule()
                                                .fill(
                                                    LinearGradient(
                                                        colors: [ClayColors.bubblegumPink, ClayColors.peachGlow],
                                                        startPoint: .leading,
                                                        endPoint: .trailing
                                                    )
                                                )
                                                .frame(width: geo.size.width * ratio)
                                        }
                                    }
                                    .frame(height: 4)
                                }

                                Button {
                                    vm.quitHeavyApp(app)
                                } label: {
                                    Text(l.t("종료", "Quit"))
                                        .font(.system(size: 10.5, weight: .bold, design: .rounded))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                }
                                .buttonStyle(BubblegumClayButtonStyle(isEmphasized: true))
                                .disabled(vm.isBusy)
                                .help(l.t("백그라운드 앱을 부드럽게 종료해요", "Quit background app smoothly"))
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(ClayColors.clayCard)
                            )
                            .transition(.asymmetric(
                                insertion: .opacity,
                                removal: .move(edge: .leading).combined(with: .opacity)
                            ))
                        }
                    }
                }
            } else {
                if topUnused.isEmpty {
                    Text(l.t("30일 이상 안 쓴 앱이 없어요", "No apps unused for 30+ days"))
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(ClayColors.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                } else {
                    VStack(spacing: 6) {
                        ForEach(topUnused) { item in
                            HStack(spacing: 9) {
                                Image(nsImage: NSWorkspace.shared.icon(forFile: item.url.path))
                                    .resizable()
                                    .frame(width: 26, height: 26)

                                VStack(alignment: .leading, spacing: 1.5) {
                                    Text(item.displayName(for: l))
                                        .font(.system(size: 11.5, weight: .bold, design: .rounded))
                                        .foregroundStyle(ClayColors.textPrimary)
                                        .lineLimit(1)
                                    Text("\(ByteCountFormatter.hwaekString(item.sizeBytes)) · \(item.displaySubtitle(for: l))")
                                        .font(.system(size: 10, weight: .medium, design: .rounded))
                                        .foregroundStyle(ClayColors.textSecondary)
                                        .lineLimit(1)
                                }

                                Spacer()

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
                                .help(l.t("이 앱은 앞으로 숨기기", "Hide this app permanently"))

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
                                .help(l.t("앱과 잔여물을 휴지통으로 비워요", "Move app + leftovers to Trash"))
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(ClayColors.clayCard)
                            )
                            .transition(.asymmetric(
                                insertion: .opacity,
                                removal: .move(edge: .leading).combined(with: .opacity)
                            ))
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }
}
