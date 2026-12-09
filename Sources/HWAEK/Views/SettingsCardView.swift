import SwiftUI

/// Clean borderless settings section integrated directly inside the Apple Liquid-Glass sheet (KR/EN live!)
struct SettingsCardView: View {
    @ObservedObject var vm: HwaekViewModel

    private var l: AppLanguage { vm.language }

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            // Summary row: Streak + Read-Only Battery (AlDente-safe)
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 4) {
                        Image(systemName: "flame.fill")
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(ClayColors.sunGold)
                        Text(l.t("\(vm.streak.streakDays)일 연속 개운", "\(vm.streak.streakDays)d Clean Streak"))
                            .font(.system(size: 11.5, weight: .bold, design: .rounded))
                            .foregroundStyle(ClayColors.textPrimary)
                    }
                    Text(l.t("누적 \(ByteCountFormatter.hwaekString(vm.streak.totalFreedBytes)) 비움", "Total \(ByteCountFormatter.hwaekString(vm.streak.totalFreedBytes)) freed"))
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundStyle(ClayColors.textSecondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    HStack(spacing: 4) {
                        Image(systemName: vm.battery.symbolName)
                            .font(.system(size: 10, weight: .bold))
                        Text(vm.battery.shortLabel(for: l))
                            .font(.system(size: 11.5, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(vm.battery.isWarmOrOvercharged ? ClayColors.coralAlert : ClayColors.mintGlass)
                    Text(vm.battery.cycleCount.map { l.t("사이클 \($0)회 · 읽기전용", "\($0) cycles · Read-only") } ?? l.t("알단테 충돌 없음", "AlDente-safe"))
                        .font(.system(size: 9.5, weight: .medium, design: .rounded))
                        .foregroundStyle(ClayColors.textSecondary)
                }
            }

            // Disk bar
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text(l.t("저장공간 여유", "Free Storage"))
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(ClayColors.textPrimary)
                    Spacer()
                    Text("\(ByteCountFormatter.hwaekString(vm.disk.availableBytes)) / \(ByteCountFormatter.hwaekString(vm.disk.totalBytes))")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(ClayColors.opalCyan)
                }
                GeometryReader { geo in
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
                            .frame(width: geo.size.width * min(1.0, max(0.05, vm.disk.usedRatio)))
                    }
                }
                .frame(height: 5)
            }

            // One-Tap Routine Switches
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 4) {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(ClayColors.bubblegumPink)
                    Text(l.t("홱! 한 번에 같이 정리", "Include in 1-Pull Clean"))
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(ClayColors.textPrimary)
                }

                Toggle(isOn: $vm.routineConfig.includeOldClutter) {
                    Text(l.t("7일 지난 캡쳐 · 중복 (1) · 오래된 zip", "7d+ screenshots · duplicates · old zips"))
                        .font(.system(size: 10.5, weight: .medium, design: .rounded))
                        .foregroundStyle(ClayColors.textPrimary)
                }
                .toggleStyle(.switch)
                .controlSize(.mini)
                .tint(ClayColors.bubblegumPink)
                .onChange(of: vm.routineConfig.includeOldClutter) { _, _ in vm.updateRoutineConfig() }

                Toggle(isOn: $vm.routineConfig.autoTidyDesktop) {
                    Text(l.t("바탕화면 파일 ‘홱 정리함’으로 모으기", "Gather Desktop files into dated folder"))
                        .font(.system(size: 10.5, weight: .medium, design: .rounded))
                        .foregroundStyle(ClayColors.textPrimary)
                }
                .toggleStyle(.switch)
                .controlSize(.mini)
                .tint(ClayColors.bubblegumPink)
                .onChange(of: vm.routineConfig.autoTidyDesktop) { _, _ in vm.updateRoutineConfig() }

                Toggle(isOn: $vm.routineConfig.autoQuitHiddenHeavyApps) {
                    Text(l.t("숨겨둔(⌘H) 무거운 앱 자동 종료", "Auto-quit hidden (⌘H) heavy apps"))
                        .font(.system(size: 10.5, weight: .medium, design: .rounded))
                        .foregroundStyle(ClayColors.textPrimary)
                }
                .toggleStyle(.switch)
                .controlSize(.mini)
                .tint(ClayColors.bubblegumPink)
                .onChange(of: vm.routineConfig.autoQuitHiddenHeavyApps) { _, _ in vm.updateRoutineConfig() }

                Toggle(isOn: $vm.routineConfig.emptyTrashOnOneTap) {
                    Text(l.t("휴지통까지 영구 비우기 (복구 불가)", "Also empty Trash permanently (no undo)"))
                        .font(.system(size: 10.5, weight: .medium, design: .rounded))
                        .foregroundStyle(ClayColors.textPrimary)
                }
                .toggleStyle(.switch)
                .controlSize(.mini)
                .tint(ClayColors.coralAlert)
                .onChange(of: vm.routineConfig.emptyTrashOnOneTap) { _, _ in vm.updateRoutineConfig() }
            }

            // Launch at Login + Morning schedule
            VStack(alignment: .leading, spacing: 7) {
                Toggle(isOn: $vm.launchAtLogin) {
                    Text(l.t("맥북 켤 때 자동 실행", "Launch at Login"))
                        .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                        .foregroundStyle(ClayColors.textPrimary)
                }
                .toggleStyle(.switch)
                .controlSize(.mini)
                .tint(ClayColors.mintGlass)
                .onChange(of: vm.launchAtLogin) { _, _ in
                    vm.toggleLaunchAtLogin()
                }
                Toggle(isOn: $vm.morningEnabled) {
                    VStack(alignment: .leading, spacing: 1.5) {
                        Text(l.t("매일 아침 자동 알림", "Daily Morning Reminder"))
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .foregroundStyle(ClayColors.textPrimary)
                        Text(l.t("정해진 시간에 가볍게 알려드려요", "Gentle daily ping to peel clutter"))
                            .font(.system(size: 9.5, weight: .regular, design: .rounded))
                            .foregroundStyle(ClayColors.textSecondary)
                    }
                }
                .toggleStyle(.switch)
                .controlSize(.mini)
                .tint(ClayColors.bubblegumPink)
                .onChange(of: vm.morningEnabled) { _, _ in
                    vm.updateMorningSchedule()
                }

                if vm.morningEnabled {
                    HStack(spacing: 8) {
                        Text(l.t("알림 시간", "Time"))
                            .font(.system(size: 10.5, weight: .medium, design: .rounded))
                            .foregroundStyle(ClayColors.textSecondary)
                        Spacer()
                        Picker("시", selection: $vm.morningHour) {
                            ForEach(5..<24, id: \.self) { h in
                                Text(l.t("\(h)시", "\(h):00")).tag(h)
                            }
                        }
                        .labelsHidden()
                        .frame(width: 64)
                        .onChange(of: vm.morningHour) { _, _ in vm.updateMorningSchedule() }

                        Picker("분", selection: $vm.morningMinute) {
                            ForEach([0, 10, 15, 20, 30, 40, 45, 50], id: \.self) { m in
                                Text(String(format: l.t("%02d분", ":%02d"), m)).tag(m)
                            }
                        }
                        .labelsHidden()
                        .frame(width: 64)
                        .onChange(of: vm.morningMinute) { _, _ in vm.updateMorningSchedule() }
                    }
                }
            }

            // Quiet footer actions
            HStack(spacing: 10) {
                Button(l.t("디스크 권한", "Disk Access")) { vm.openFullDiskAccessSettings() }
                    .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(ClayColors.textSecondary)
                    .buttonStyle(.plain)

                Button(l.t("재스캔", "Rescan")) { vm.refreshAll() }
                    .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(ClayColors.opalCyan)
                    .buttonStyle(.plain)

                if vm.ignoredItemsCount > 0 {
                    Button(l.t("숨김 초기화(\(vm.ignoredItemsCount))", "Unhide(\(vm.ignoredItemsCount))")) {
                        vm.resetIgnoredItems()
                    }
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundStyle(ClayColors.sunGold)
                    .buttonStyle(.plain)
                }

                Spacer()

                Button(l.t("앱 종료", "Quit")) { vm.quitHwaekApp() }
                    .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(ClayColors.coralAlert)
                    .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }
}
