import SwiftUI

struct ProfileEditor: View {
    @EnvironmentObject private var store: ProfileStore
    @Environment(\.dismiss) private var dismiss
    @State private var draft: MakeProfile
    @State private var languages: String

    init(profile: MakeProfile) {
        _draft = State(initialValue: profile)
        _languages = State(initialValue: profile.languages.joined(separator: ","))
    }

    var body: some View {
        NavigationView {
            Form {
                basic
                identity
                hardware
                network
                locale
                web
                graphics
                injection
            }
            .navigationTitle("编辑指纹")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        draft.languages = languages
                            .split(separator: ",")
                            .map { $0.trimmingCharacters(in: .whitespaces) }
                            .filter { !$0.isEmpty }
                        if draft.languages.isEmpty { draft.languages = [draft.locale] }
                        store.update(draft)
                        dismiss()
                    }
                    .font(.system(size: 15, weight: .semibold))
                }
            }
        }
    }

    private var basic: some View {
        Section("基本") {
            TextField("名称", text: $draft.name)
            TextField("首页", text: $draft.homeURL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.URL)
            Toggle("固定指纹（不随启动变化）", isOn: $draft.pinned)
        }
    }

    private var identity: some View {
        Section {
            InfoRow(label: "Serial", value: draft.serial)
            InfoRow(label: "IOPlatformUUID", value: draft.ioPlatformUUID)
            InfoRow(label: "IDFV", value: draft.idfv)
            InfoRow(label: "IDFA", value: draft.idfa)
            InfoRow(label: "OpenUDID", value: draft.openUDID)
            Button("重新生成整套身份") {
                draft.serial = MakeProfile.randomSerial()
                draft.ioPlatformUUID = UUID().uuidString
                draft.idfv = UUID().uuidString
                draft.idfa = MakeProfile.randomIDFA()
                draft.openUDID = MakeProfile.randomOpenUDID()
            }
        } header: {
            Text("身份（对应 Make 的 Serial / UUID / IDFV / IDFA）")
        } footer: {
            Text("这些值只对原生 App 有意义，网页读不到；浏览器里保留它们是为了让配置与改机参数一一对应。")
        }
    }

    private var hardware: some View {
        Section("硬件") {
            Picker("机型", selection: $draft.model) {
                ForEach(DeviceCatalog.phones.map(\.name) + DeviceCatalog.pads.map(\.name), id: \.self) {
                    Text($0).tag($0)
                }
            }
            Picker("系统版本", selection: $draft.systemVersion) {
                ForEach(DeviceCatalog.versions, id: \.self) { Text($0).tag($0) }
            }
            InfoRow(label: "ProductType", value: draft.productType)
            Stepper("磁盘 \(draft.diskTotalGB) GB", value: $draft.diskTotalGB, in: 16...1024, step: 16)
            Stepper(String(format: "可用 %.1f GB", draft.diskFreeGB), value: $draft.diskFreeGB, in: 1...900, step: 0.5)
            Stepper("电量 \(draft.batteryLevel)%", value: $draft.batteryLevel, in: 1...100)
            Stepper(String(format: "亮度 %.0f%%", draft.brightness * 100), value: $draft.brightness, in: 0.01...1, step: 0.01)
        }
    }

    private var network: some View {
        Section("网络") {
            InfoRow(label: "MAC", value: draft.macWLAN)
            TextField("SSID", text: $draft.ssid)
            TextField("BSSID", text: $draft.bssid)
            Stepper("RSSI \(draft.wifiRSSI) dBm", value: $draft.wifiRSSI, in: -95 ... -30)
            TextField("运营商", text: $draft.carrierName)
            HStack {
                TextField("MCC", text: $draft.carrierMCC)
                TextField("MNC", text: $draft.carrierMNC)
                TextField("ISO", text: $draft.carrierISO)
            }
            .textInputAutocapitalization(.never)
        }
    }

    private var locale: some View {
        Section("语言与时区") {
            Picker("Locale", selection: $draft.locale) {
                ForEach(Array(DeviceCatalog.localeLanguage.keys).sorted(), id: \.self) {
                    Text($0).tag($0)
                }
            }
            TextField("language", text: $draft.language)
                .textInputAutocapitalization(.never)
            TextField("languages（逗号分隔）", text: $languages)
                .textInputAutocapitalization(.never)
            Picker("时区", selection: $draft.timezone) {
                ForEach(DeviceCatalog.timezones, id: \.self) { Text($0).tag($0) }
            }
        }
    }

    private var web: some View {
        Section {
            TextEditor(text: $draft.userAgent)
                .font(.system(size: 11, design: .monospaced))
                .frame(minHeight: 70)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            Stepper("宽 \(draft.screenWidth)", value: $draft.screenWidth, in: 320...1366)
            Stepper("高 \(draft.screenHeight)", value: $draft.screenHeight, in: 480...1366)
            Stepper(String(format: "像素比 %.2f", draft.devicePixelRatio), value: $draft.devicePixelRatio, in: 1...3, step: 0.5)
            Stepper("CPU 核心 \(draft.hardwareConcurrency)", value: $draft.hardwareConcurrency, in: 1...16)
            Stepper("内存 \(draft.deviceMemory) GB", value: $draft.deviceMemory, in: 1...16)
            Stepper("触摸点 \(draft.maxTouchPoints)", value: $draft.maxTouchPoints, in: 0...10)
        } header: {
            Text("Web 指纹")
        } footer: {
            Text("UA 由 customUserAgent 整体替换，与 navigator.userAgent 保持一致。屏幕值会覆盖 JS 读到的 screen / devicePixelRatio。")
        }
    }

    private var graphics: some View {
        Section {
            Picker("Canvas 模式", selection: $draft.canvasMode) {
                Text("Make 公式").tag("make")
                Text("随机噪声").tag("noise")
                Text("关闭").tag("off")
            }
            Stepper("种子 \(draft.canvasSeed)", value: $draft.canvasSeed, in: 0...255, step: 4)
            Stepper("偏移 \(draft.canvasOffset)", value: $draft.canvasOffset, in: 0...255)
            Picker("WebGL 模式", selection: $draft.webglMode) {
                Text("Make 公式").tag("make")
                Text("自定义").tag("custom")
                Text("关闭").tag("off")
            }
            TextField("WebGL 厂商", text: $draft.webglVendor)
            TextField("WebGL 渲染器", text: $draft.webglRenderer)
            TextField("ANGLE 细节", text: $draft.webglRendererDetail)
        } header: {
            Text("图形指纹")
        } footer: {
            Text("Make 公式：每像素 i（步长 4），当 ((i + 种子) & 7) == 0 时 R += 偏移、G += 种子 & 3。种子必须能被 4 整除才会命中，这是原包的行为。")
        }
    }

    private var injection: some View {
        Section {
            Toggle("XHR / fetch 注入 IDFA", isOn: $draft.injectIDFA)
            TextField("字段名", text: $draft.idfaKey)
                .textInputAutocapitalization(.never)
            Toggle("同时写 advertising_id / advertisingIdentifier", isOn: $draft.idfaExtra)
            Toggle("屏蔽 WebRTC 本地候选", isOn: $draft.blockWebRTC)
        } header: {
            Text("注入（对应 Make 的 HTTP.inject.idfa）")
        } footer: {
            Text("开启后，JSON 与表单 POST 会被补上 IDFA 字段，复刻 Make 对混合页面的处理方式。")
        }
    }
}
