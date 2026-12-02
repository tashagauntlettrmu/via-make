import SwiftUI

struct MachineCenter: View {
    @EnvironmentObject private var store: ProfileStore
    @Environment(\.dismiss) private var dismiss
    let onSelfCheck: () -> Void
    let controller: BrowserController?

    @State private var showEditor = false
    @State private var rolling = false
    @State private var cameraReport: String?

    private var profile: MakeProfile { store.selected ?? MakeProfile() }
    private var conflicts: [Conflict] { Coherence.conflicts(profile) }

    var body: some View {
        NavigationView {
            Form {
                header
                if !conflicts.isEmpty { conflictSection }
                deviceSection
                networkSection
                localeSection
                webSection
                rulesSection
                lifecycleSection
                advancedSection
                maintenanceSection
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
            .alert("相机自检", isPresented: Binding(
                get: { cameraReport != nil },
                set: { if !$0 { cameraReport = nil } }
            )) {
                Button("好", role: .cancel) { cameraReport = nil }
            } message: {
                Text(cameraReport ?? "")
            }
        }
    }

    // MARK: header

    private var header: some View {
        Section {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Text(profile.model).font(.system(size: 17, weight: .semibold))
                    Text("iOS \(profile.systemVersion)")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(Coherence.score(profile))")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundStyle(scoreColor)
                }
                Text("\(profile.screenWidth)×\(profile.screenHeight) @\(SelfCheck.trimmed(profile.devicePixelRatio)) · \(profile.hardwareConcurrency) 核 · \(profile.deviceMemory)GB · \(profile.timezone)")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                ProgressView(value: Double(Coherence.score(profile)), total: 100).tint(scoreColor)

                HStack(spacing: 10) {
                    Button {
                        roll()
                    } label: {
                        Label(rolling ? "生成中…" : "换一台", systemImage: "dice")
                            .font(.system(size: 12, weight: .medium))
                    }
                    .buttonStyle(.bordered)
                    .disabled(rolling)

                    Button {
                        showEditor = true
                    } label: {
                        Label("逐项编辑", systemImage: "slider.horizontal.3")
                            .font(.system(size: 12, weight: .medium))
                    }
                    .buttonStyle(.bordered)
                }
            }
            .padding(.vertical, 2)
        }
    }

    private var scoreColor: Color {
        let score = Coherence.score(profile)
        if score >= 90 { return .green }
        if score >= 70 { return .orange }
        return .red
    }

    private func roll() {
        rolling = true
        Task {
            if profile.rules.followIP {
                await store.regenerateSelectedFollowingIP()
            } else {
                store.regenerateSelected()
            }
            rolling = false
        }
    }

    // MARK: conflicts

    private var conflictSection: some View {
        Section {
            ForEach(conflicts.prefix(3)) { item in
                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: item.level == .error ? "xmark.octagon.fill" : "exclamationmark.triangle.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(item.level == .error ? Color.red : Color.orange)
                    Text(item.text).font(.system(size: 12))
                }
                .padding(.vertical, 1)
            }
            if conflicts.count > 3 {
                Text("还有 \(conflicts.count - 3) 项…").font(.system(size: 11)).foregroundStyle(.secondary)
            }
        } header: {
            Text("冲突")
        }
    }

    // MARK: sections

    private var deviceSection: some View {
        Section("设备") {
            row("机型", profile.model)
            row("系统版本", profile.systemVersion)
            row("屏幕", "\(profile.screenWidth)×\(profile.screenHeight) · \(SelfCheck.trimmed(profile.devicePixelRatio))x")
            row("核心 / 内存", "\(profile.hardwareConcurrency) 核 / \(profile.deviceMemory)GB")
        }
    }

    private var networkSection: some View {
        Section {
            row("运营商", "\(profile.carrierName) · \(profile.carrierMCC)-\(profile.carrierMNC)")
            row("Wi-Fi", profile.ssid)
            row("MAC", profile.macWLAN, mono: true)
            row("跟随 IP", profile.rules.followIP
                ? "开 · \(profile.rules.ipOffsetKm) km 内偏移"
                : "关")
        } header: {
            Text("网络")
        } footer: {
            Text("「跟随 IP」开启后，换机会先查出口 IP，再按城市推导时区、坐标。")
        }
    }

    private var localeSection: some View {
        Section("语言与时区") {
            row("时区", profile.timezone)
            row("语言", profile.languages.joined(separator: ","))
            row("Accept-Language", profile.acceptLanguage, mono: true)
            row("定位", String(format: "%.4f, %.4f", profile.latitude, profile.longitude))
        }
    }

    private var webSection: some View {
        Section("Web 指纹") {
            row("User-Agent", profile.userAgent, mono: true, lines: 2)
            row("Canvas", "\(profile.canvasMode) · \(profile.canvasSeed)/\(profile.canvasOffset)")
            row("WebGL", profile.webglMode == "make"
                ? "Apple \(String(profile.canvasSeed, radix: 16)) · \(profile.webglRendererDetail)"
                : profile.webglRendererDetail)
            row("WebRTC", profile.blockWebRTC ? "阻断本地候选" : "放行")
        }
    }

    private var rulesSection: some View {
        Section {
            NavigationLink(destination: RandomRulesView(profile: profile).environmentObject(store)) {
                HStack {
                    Label("随机参数规则", systemImage: "dice")
                    Spacer()
                    Text(rulesSummary).font(.system(size: 11)).foregroundStyle(.secondary)
                }
            }
        } header: {
            Text("改机规则")
        } footer: {
            Text("空池 = 全部可选；只会在勾选的机型 / 版本 / 运营商 / 时区里抽。")
        }
    }

    private var rulesSummary: String {
        let r = profile.rules
        let m = r.modelPool.isEmpty ? "全部机型" : "\(r.modelPool.count) 机型"
        let v = r.versionPool.isEmpty ? "全部版本" : "\(r.versionPool.count) 版本"
        let c = r.carrierPool.isEmpty ? "全部运营商" : "\(r.carrierPool.count) 运营商"
        return "\(m) · \(v) · \(c)"
    }

    private var lifecycleSection: some View {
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
        } header: {
            Text("生命周期")
        }
    }

    private var advancedSection: some View {
        Section {
            NavigationLink(destination: IdentityView(profile: profile).environmentObject(store)) {
                Label("身份与注入", systemImage: "person.text.rectangle")
            }
        }
    }

    private var maintenanceSection: some View {
        Section {
            Button { onSelfCheck() } label: {
                Label("自检：读取页面实际值", systemImage: "checkmark.seal")
            }
            Button {
                Task { cameraReport = await controller?.cameraDiagnostics() ?? "没有打开的页面" }
            } label: {
                Label("相机自检", systemImage: "camera")
            }
            Button { store.newRandom() } label: {
                Label("新建一套指纹", systemImage: "plus.circle")
            }
            Button { Task { await SiteData.clearAll() } } label: {
                Label("清空站点数据", systemImage: "trash")
            }
        } header: {
            Text("维护")
        }
    }


    // MARK: row

    private func row(_ label: String, _ value: String, mono: Bool = false, lines: Int = 1) -> some View {
        HStack(alignment: .top) {
            Text(label).font(.system(size: 13))
            Spacer(minLength: 12)
            Text(value)
                .font(.system(size: 12, design: mono ? .monospaced : .default))
                .foregroundStyle(.secondary)
                .lineLimit(lines)
                .truncationMode(.middle)
                .multilineTextAlignment(.trailing)
        }
    }
}
