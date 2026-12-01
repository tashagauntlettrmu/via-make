import SwiftUI
import WebKit

struct MachineCenter: View {
    @EnvironmentObject private var store: ProfileStore
    @Environment(\.dismiss) private var dismiss
    let onSelfCheck: () -> Void

    @State private var showEditor = false

    private var profile: MakeProfile { store.selected ?? MakeProfile() }
    private var conflicts: [Conflict] { Coherence.conflicts(profile) }

    var body: some View {
        NavigationView {
            Form {
                header
                if !conflicts.isEmpty { conflictSection }
                ForEach(MachineSection.allCases) { section in
                    Section {
                        rows(for: section)
                    } header: {
                        HStack {
                            Text(section.title)
                            Spacer()
                            Button {
                                toggleLock(section)
                            } label: {
                                Image(systemName: profile.locked.contains(section.rawValue) ? "lock.fill" : "lock.open")
                                    .font(.system(size: 11))
                                    .foregroundStyle(profile.locked.contains(section.rawValue) ? Color.accentColor : Color.secondary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                lifecycle
                rulesSection
                footer
            }
            .navigationTitle("改机中心")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("完成") { dismiss() }
                }
            }
            .sheet(isPresented: $showEditor) {
                if let selected = store.selected {
                    ProfileEditor(profile: selected).environmentObject(store)
                }
            }
        }
    }

    // MARK: header

    private var header: some View {
        Section {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline) {
                    Text(profile.model)
                        .font(.system(size: 17, weight: .semibold))
                    Text("iOS \(profile.systemVersion)")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(Coherence.score(profile))")
                        .font(.system(size: 19, weight: .bold, design: .rounded))
                        .foregroundStyle(scoreColor)
                }
                Text("\(profile.screenWidth)×\(profile.screenHeight) @\(SelfCheck.trimmed(profile.devicePixelRatio)) · \(profile.hardwareConcurrency) 核 · \(profile.deviceMemory)GB · \(profile.timezone)")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                ProgressView(value: Double(Coherence.score(profile)), total: 100)
                    .tint(scoreColor)
                HStack(spacing: 10) {
                    Button {
                        store.regenerateSelected()
                    } label: {
                        Label("换一台", systemImage: "dice")
                            .font(.system(size: 12, weight: .medium))
                    }
                    .buttonStyle(.bordered)

                    Button {
                        showEditor = true
                    } label: {
                        Label("逐项编辑", systemImage: "slider.horizontal.3")
                            .font(.system(size: 12, weight: .medium))
                    }
                    .buttonStyle(.bordered)
                }
            }
            .padding(.vertical, 4)
        }
    }

    private var scoreColor: Color {
        let score = Coherence.score(profile)
        if score >= 90 { return .green }
        if score >= 70 { return .orange }
        return .red
    }

    private var conflictSection: some View {
        Section("冲突") {
            ForEach(conflicts) { item in
                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: item.level == .error ? "xmark.octagon.fill" : "exclamationmark.triangle.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(item.level == .error ? Color.red : Color.orange)
                    Text(item.text)
                        .font(.system(size: 12))
                }
                .padding(.vertical, 1)
            }
        }
    }

    // MARK: rows

    @ViewBuilder
    private func rows(for section: MachineSection) -> some View {
        switch section {
        case .identity:
            param("Serial", profile.serial, .native)
            param("IDFV", profile.idfv, .native)
            param("IDFA", profile.idfa, .native)
            param("OpenUDID", profile.openUDID, .native)
            param("开机时长", "\(profile.uptimeSeconds / 3600) 小时", .native)
        case .hardware:
            param("机型", profile.model, .web)
            param("系统版本", profile.systemVersion, .web)
            param("屏幕", "\(profile.screenWidth)×\(profile.screenHeight)", .web)
            param("像素比", SelfCheck.trimmed(profile.devicePixelRatio), .web)
            param("核心 / 内存", "\(profile.hardwareConcurrency) / \(profile.deviceMemory)GB", .web)
            param("磁盘", "\(profile.diskTotalGB)GB · 剩 \(String(format: "%.1f", profile.diskFreeGB))GB", .native)
            param("电量 / 亮度", "\(profile.batteryLevel)% / \(Int(profile.brightness * 100))%", .native)
        case .network:
            param("MAC", profile.macWLAN, .native)
            param("SSID / BSSID", "\(profile.ssid) / \(profile.bssid)", .native)
            param("信号", "\(profile.wifiRSSI) dBm", .native)
            param("运营商", "\(profile.carrierName) \(profile.carrierMCC)-\(profile.carrierMNC)", .native)
        case .location:
            param("经纬度", String(format: "%.4f, %.4f", profile.latitude, profile.longitude), .native)
            param("场景", profile.countryScene, .native)
        case .locale:
            param("locale", profile.locale, .web)
            param("language", profile.language, .web)
            param("languages", profile.languages.joined(separator: ","), .web)
            param("Accept-Language", profile.acceptLanguage, .web, truncated: true)
            param("时区", profile.timezone, .web)
        case .web:
            param("User-Agent", profile.userAgent, .web, truncated: true)
            param("Canvas", "\(profile.canvasMode) · 种子 \(profile.canvasSeed) / \(profile.canvasOffset)", .web)
            param("WebGL", profile.webglMode == "make"
                  ? "Apple \(String(profile.canvasSeed, radix: 16)) · \(profile.webglRendererDetail)"
                  : profile.webglRenderer, .web)
            param("Audio 种子", profile.audioSeed, .web, truncated: true)
            param("WebRTC", profile.blockWebRTC ? "阻断本地候选" : "放行", .web)
        case .injection:
            param("IDFA 注入", profile.injectIDFA ? "开" : "关", .mixed)
            param("字段名", profile.idfaKey, .mixed)
            param("附加字段", profile.idfaExtra ? "advertising_id / advertisingIdentifier" : "关", .mixed)
        }
    }

    private enum Badge {
        case web, native, mixed
        var text: String {
            switch self {
            case .web: return "Web"
            case .native: return "原生"
            case .mixed: return "混合"
            }
        }
        var color: Color {
            switch self {
            case .web: return .blue
            case .native: return .gray
            case .mixed: return .purple
            }
        }
    }

    private func param(_ label: String, _ value: String, _ badge: Badge, truncated: Bool = false) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.system(size: 12))
                Text(value)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(truncated ? 2 : 1)
                    .truncationMode(.middle)
            }
            Spacer()
            Text(badge.text)
                .font(.system(size: 9, weight: .medium))
                .padding(.horizontal, 5)
                .padding(.vertical, 2)
                .background(badge.color.opacity(0.14), in: Capsule())
                .foregroundStyle(badge.color)
        }
    }

    // MARK: lifecycle

    private var lifecycle: some View {
        Section {
            Toggle("每次启动生成新指纹", isOn: Binding(
                get: { profile.ephemeral },
                set: { value in
                    var next = profile
                    next.ephemeral = value
                    next.pinned = !value
                    store.update(next)
                }
            ))
            Toggle("每次启动清空站点数据", isOn: Binding(
                get: { profile.autoWipeStorage },
                set: { value in
                    var next = profile
                    next.autoWipeStorage = value
                    store.update(next)
                }
            ))
            Text(profile.ephemeral
                 ? "冷启动时整机指纹重新生成，锁定的分组保持不变。"
                 : "当前指纹固定，适合需要保持登录态的场景。")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        } header: {
            Text("生命周期")
        }
    }

    private var rulesSection: some View {
        Section {
            NavigationLink(destination: RandomRulesView(profile: profile).environmentObject(store)) {
                HStack {
                    Label("随机参数规则", systemImage: "dice")
                    Spacer()
                    Text(rulesSummary)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
            }
        } header: {
            Text("改机规则")
        } footer: {
            Text("空池表示全部可选；「换一台」只会在选中的机型 / 版本 / 时区里抽。")
        }
    }

    private var rulesSummary: String {
        let r = profile.rules
        let m = r.modelPool.isEmpty ? "全部机型" : "\(r.modelPool.count) 机型"
        let v = r.versionPool.isEmpty ? "全部版本" : "\(r.versionPool.count) 版本"
        let t = r.timezonePool.isEmpty ? "全部时区" : "\(r.timezonePool.count) 时区"
        return "\(m) · \(v) · \(t)"
    }

    private var footer: some View {
        Section {
            Button {
                onSelfCheck()
            } label: {
                Label("自检：读取页面实际值", systemImage: "checkmark.seal")
            }
            Button {
                store.newRandom()
            } label: {
                Label("新建一套随机指纹", systemImage: "plus.circle")
            }
            Button {
                Task { await SiteData.clearAll() }
            } label: {
                Label("清空站点数据", systemImage: "trash")
            }
        }
    }

    private func toggleLock(_ section: MachineSection) {
        var next = profile
        if let index = next.locked.firstIndex(of: section.rawValue) {
            next.locked.remove(at: index)
        } else {
            next.locked.append(section.rawValue)
        }
        store.update(next)
    }
}
