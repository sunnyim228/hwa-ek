import SwiftUI
import AppKit

/// Calm, decluttered Apps & Speed section with TRUE total process-tree RAM/CPU + Live RAM Pressure!
struct HeavyAppsView: View {
    @ObservedObject var vm: HwaekViewModel

    private var l: AppLanguage { vm.language }

    private var maxMem: Int64 {
        max(vm.heavyApps.first?.memoryBytes ?? 1, 1)
    }

    private var topRunning: [RunningAppInfo] {
        Array(vm.heavyApps.prefix(5))
    }

    private var ghostApps: [RunningAppInfo] {
        vm.heavyApps.filter { $0.isBackgroundGhost && !$0.isActive && ($0.memoryBytes >= 150 * 1024 * 1024 || $0.cpuPercent >= 8.0) }
    }

    private var topUnused: [CleanableItem] {
        Array(vm.items(for: CleanupCategory.apps).prefix(5))
    }

    private var enabledAgentsCount: Int {
        vm.startupAgents.filter { $0.isEnabled }.count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 4) {
                segmentPill(index: 0, title: l.t("켜진 앱", "Running"))
                segmentPill(
                    index: 1,
                    title: enabledAgentsCount > 0
                        ? l.t("자동 실행 \(enabledAgentsCount)", "Startup \(enabledAgentsCount)")
                        : l.t("자동 실행", "Startup")
                )
                segmentPill(index: 2, title: l.t("안 쓴 앱", "Unused"))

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

            if vm.appsSubSegment == 0 {
                // Live System RAM Pressure & Compressed Memory Diagnostic Card
                SystemMemoryBanner(vm: vm, ghostApps: ghostApps)

                if topRunning.isEmpty {
                    Text(l.t("지금 맥북을 무겁게 하는 앱이 없어요", "No heavy apps slowing your Mac down"))
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(ClayColors.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                } else {
                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(spacing: 6) {
                            ForEach(topRunning) { app in
                                HStack(spacing: 9) {
                                    if let icon = app.icon {
                                        Image(nsImage: icon)
                                            .resizable()
                                            .frame(width: 26, height: 26)
                                    }
                                    VStack(alignment: .leading, spacing: 3.5) {
                                        HStack(spacing: 4) {
                                            Text(app.name)
                                                .font(.system(size: 11.5, weight: .bold, design: .rounded))
                                                .foregroundStyle(ClayColors.textPrimary)
                                                .lineLimit(1)

                                            if app.isBackgroundGhost {
                                                Text(l.t("창 없음", "Idle"))
                                                    .font(.system(size: 8.5, weight: .heavy, design: .rounded))
                                                    .foregroundStyle(ClayColors.bubblegumPink)
                                                    .padding(.horizontal, 5)
                                                    .padding(.vertical, 1.5)
                                                    .background(Capsule().fill(ClayColors.bubblegumPink.opacity(0.14)))
                                            }

                                            if app.cpuPercent >= 10.0 {
                                                Text("CPU \(Int(app.cpuPercent.rounded()))%")
                                                    .font(.system(size: 8.5, weight: .heavy, design: .rounded))
                                                    .foregroundStyle(ClayColors.coralAlert)
                                                    .padding(.horizontal, 5)
                                                    .padding(.vertical, 1.5)
                                                    .background(Capsule().fill(ClayColors.coralAlert.opacity(0.14)))
                                            }

                                            Spacer(minLength: 2)

                                            Text(ByteCountFormatter.hwaekString(app.memoryBytes))
                                                .font(.system(size: 10.5, weight: .heavy, design: .rounded))
                                                .foregroundStyle(app.memoryBytes >= 1_000 * 1024 * 1024 ? ClayColors.coralAlert : ClayColors.sunGold)
                                        }

                                        HStack(spacing: 6) {
                                            GeometryReader { geo in
                                                let ratio = min(1.0, max(0.08, Double(app.memoryBytes) / Double(maxMem)))
                                                ZStack(alignment: .leading) {
                                                    Capsule().fill(ClayColors.clayWell)
                                                    Capsule()
                                                        .fill(
                                                            LinearGradient(
                                                                colors: app.memoryBytes >= 1_000 * 1024 * 1024
                                                                    ? [ClayColors.coralAlert, ClayColors.bubblegumPink]
                                                                    : [ClayColors.bubblegumPink, ClayColors.peachGlow],
                                                                startPoint: .leading,
                                                                endPoint: .trailing
                                                            )
                                                        )
                                                        .frame(width: geo.size.width * ratio)
                                                }
                                            }
                                            .frame(height: 4)

                                            if app.processCount > 1 {
                                                Text(l.t("하위 \(app.processCount)개", "\(app.processCount) procs"))
                                                    .font(.system(size: 8.5, weight: .semibold, design: .rounded))
                                                    .foregroundStyle(ClayColors.textSecondary.opacity(0.8))
                                            }
                                        }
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
                                    .help(l.t("앱과 모든 Helper 자식 프로세스를 안전 종료해요", "Safely quit app and all its helper processes"))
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
                    .frame(maxHeight: 220)
                }
            } else if vm.appsSubSegment == 1 {
                // Safe Reversible User LaunchAgents Manager!
                if vm.startupAgents.isEmpty {
                    Text(l.t("백그라운드 자동 실행 항목이 없어요", "No user background startup agents found"))
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(ClayColors.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                } else {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(l.t("맥북 켤 때 몰래 켜지는 항목 · 꺼도 언제든 다시 켤 수 있어요", "Runs quietly at login · 100% reversible toggle"))
                            .font(.system(size: 9.5, weight: .medium, design: .rounded))
                            .foregroundStyle(ClayColors.textSecondary)
                            .padding(.horizontal, 2)

                        ScrollView(.vertical, showsIndicators: false) {
                            VStack(spacing: 6) {
                                ForEach(vm.startupAgents) { agent in
                                    HStack(spacing: 9) {
                                        ZStack {
                                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                .fill((agent.isEnabled ? ClayColors.bubblegumPink : ClayColors.textSecondary).opacity(0.14))
                                                .frame(width: 26, height: 26)
                                            Image(systemName: agent.isProtected ? "lock.shield.fill" : (agent.isEnabled ? "bolt.circle.fill" : "pause.circle.fill"))
                                                .font(.system(size: 12, weight: .bold))
                                                .foregroundStyle(agent.isProtected ? ClayColors.mintGlass : (agent.isEnabled ? ClayColors.bubblegumPink : ClayColors.textSecondary))
                                        }

                                        VStack(alignment: .leading, spacing: 1.5) {
                                            Text(agent.title(for: l))
                                                .font(.system(size: 11.5, weight: .bold, design: .rounded))
                                                .foregroundStyle(agent.isEnabled ? ClayColors.textPrimary : ClayColors.textSecondary)
                                                .lineLimit(1)
                                            Text(agent.description(for: l))
                                                .font(.system(size: 9.5, weight: .medium, design: .rounded))
                                                .foregroundStyle(ClayColors.textSecondary)
                                                .lineLimit(1)
                                        }

                                        Spacer(minLength: 4)

                                        if agent.isProtected {
                                            Text(l.t("보호됨", "Safe"))
                                                .font(.system(size: 9.5, weight: .bold, design: .rounded))
                                                .foregroundStyle(ClayColors.mintGlass)
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 4)
                                                .background(Capsule().fill(ClayColors.mintGlass.opacity(0.14)))
                                        } else {
                                            Toggle("", isOn: Binding(
                                                get: { agent.isEnabled },
                                                set: { _ in vm.toggleStartupAgent(agent) }
                                            ))
                                            .labelsHidden()
                                            .toggleStyle(.switch)
                                            .controlSize(.mini)
                                            .tint(ClayColors.bubblegumPink)
                                            .disabled(vm.isBusy)
                                            .help(agent.isEnabled
                                                ? l.t("자동 실행 일시 중지 (파일 삭제 안 함)", "Pause startup agent (reversible)")
                                                : l.t("자동 실행 다시 켜기", "Re-enable startup agent"))
                                        }
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 7.5)
                                    .background(
                                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                                            .fill(ClayColors.clayCard.opacity(agent.isEnabled ? 1.0 : 0.65))
                                    )
                                }
                            }
                        }
                        .frame(maxHeight: 224)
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

    @ViewBuilder
    private func segmentPill(index: Int, title: String) -> some View {
        let active = (vm.appsSubSegment == index)
        Button {
            withAnimation(.spring(response: 0.24, dampingFraction: 0.82)) {
                vm.appsSubSegment = index
            }
        } label: {
            Text(title)
                .font(.system(size: 10.5, weight: active ? .bold : .medium, design: .rounded))
                .foregroundStyle(active ? ClayColors.textPrimary : ClayColors.textSecondary)
                .padding(.horizontal, 8.5)
                .padding(.vertical, 4)
                .background(Capsule().fill(active ? ClayColors.clayCard : Color.clear))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

private struct SystemMemoryBanner: View {
    @ObservedObject var vm: HwaekViewModel
    let ghostApps: [RunningAppInfo]

    private var l: AppLanguage { vm.language }
    private var mem: SystemMemoryStats { vm.memoryStats }

    private var statusColor: Color {
        if mem.isHighPressure { return ClayColors.coralAlert }
        if mem.isElevated { return ClayColors.sunGold }
        return ClayColors.mintGlass
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Circle()
                    .fill(statusColor)
                    .frame(width: 7, height: 7)
                Text(l.t(
                    "RAM \(ByteCountFormatter.hwaekString(mem.usedBytes)) / \(ByteCountFormatter.hwaekString(mem.totalBytes))",
                    "RAM \(ByteCountFormatter.hwaekString(mem.usedBytes)) / \(ByteCountFormatter.hwaekString(mem.totalBytes))"
                ))
                .font(.system(size: 10.5, weight: .heavy, design: .rounded))
                .foregroundStyle(ClayColors.textPrimary)

                Text(mem.statusBadge(for: l))
                    .font(.system(size: 9, weight: .heavy, design: .rounded))
                    .foregroundStyle(statusColor)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(statusColor.opacity(0.14)))

                Spacer()

                if mem.uptimeDays > 0 {
                    Text(l.t("\(mem.uptimeDays)일 가동", "\(mem.uptimeDays)d up"))
                        .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                        .foregroundStyle(ClayColors.textSecondary)
                }
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(ClayColors.clayWell)
                    Capsule()
                        .fill(statusColor)
                        .frame(width: geo.size.width * max(0.06, mem.usedRatio))
                }
            }
            .frame(height: 4.5)

            if let advice = mem.adviceText(for: l) {
                Text(advice)
                    .font(.system(size: 9.5, weight: .medium, design: .rounded))
                    .foregroundStyle(ClayColors.textSecondary)
                    .lineLimit(2)
            }

            if !ghostApps.isEmpty {
                let ghostBytes = ghostApps.reduce(Int64(0)) { $0 + $1.memoryBytes }
                Button {
                    vm.boostAppSpeedNow()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "bolt.fill")
                            .font(.system(size: 9.5, weight: .bold))
                        Text(l.t(
                            "창 없는 앱 \(ghostApps.count)개 한 번에 정리 (\(ByteCountFormatter.hwaekString(ghostBytes)))",
                            "Quit \(ghostApps.count) idle app(s) (\(ByteCountFormatter.hwaekString(ghostBytes)))"
                        ))
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 5.5)
                }
                .buttonStyle(BubblegumClayButtonStyle(isEmphasized: true))
                .disabled(vm.isBusy)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(ClayColors.clayCard)
        )
    }
}
