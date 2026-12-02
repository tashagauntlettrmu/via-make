import Foundation

enum MachineSection: String, CaseIterable, Identifiable {
    case identity, hardware, network, location, locale, web, injection

    var id: String { rawValue }

    var title: String {
        switch self {
        case .identity: return "身份"
        case .hardware: return "硬件"
        case .network: return "网络"
        case .location: return "定位"
        case .locale: return "语言与时区"
        case .web: return "Web 指纹"
        case .injection: return "注入"
        }
    }
}

struct Conflict: Identifiable {
    enum Level: Equatable { case error, warning }
    let id = UUID()
    let level: Level
    let text: String
}

enum Coherence {
    static func catalog(for model: String) -> DeviceModel? {
        DeviceCatalog.model(named: model)
    }

    static func conflicts(_ p: MakeProfile) -> [Conflict] {
        var out: [Conflict] = []

        if let device = catalog(for: p.model) {
            if device.width != p.screenWidth || device.height != p.screenHeight {
                out.append(.init(level: .error, text: "屏幕 \(p.screenWidth)×\(p.screenHeight) 与 \(p.model) 的 \(device.width)×\(device.height) 不符"))
            }
            if abs(device.scale - p.devicePixelRatio) > 0.001 {
                out.append(.init(level: .warning, text: "像素比 \(p.devicePixelRatio) 与机型不符（应为 \(device.scale)）"))
            }
            if device.cores != p.hardwareConcurrency {
                out.append(.init(level: .warning, text: "核心数 \(p.hardwareConcurrency) 与机型不符（应为 \(device.cores)）"))
            }
            if device.memory != p.deviceMemory {
                out.append(.init(level: .warning, text: "内存 \(p.deviceMemory)GB 与机型不符（应为 \(device.memory)GB）"))
            }
            let major = Int(p.systemVersion.split(separator: ".").first ?? "0") ?? 0
            if major > device.maxIOSMajor {
                out.append(.init(level: .error, text: "\(p.model) 最高只支持 iOS \(device.maxIOSMajor)，当前是 \(p.systemVersion)"))
            }
        } else {
            out.append(.init(level: .warning, text: "机型 \(p.model) 不在设备库里"))
        }

        let versionToken = p.systemVersion.replacingOccurrences(of: ".", with: "_")
        if !p.userAgent.contains(versionToken) {
            out.append(.init(level: .error, text: "UA 里的系统版本与 \(p.systemVersion) 不一致"))
        }
        let platformToken = p.platform == "iPad" ? "iPad" : "iPhone"
        if !p.userAgent.contains(platformToken) {
            out.append(.init(level: .error, text: "UA 与 platform=\(p.platform) 不一致"))
        }

        if p.canvasMode == "make" && p.canvasSeed % 4 != 0 {
            out.append(.init(level: .warning, text: "Canvas 种子 \(p.canvasSeed) 不是 4 的倍数，Make 公式不会改动任何像素"))
        }

        if let primary = p.languages.first, primary != p.locale {
            out.append(.init(level: .warning, text: "languages 首项 \(primary) 与 locale \(p.locale) 不一致"))
        }
        if !p.languages.contains(where: { $0.hasPrefix(p.language) }) {
            out.append(.init(level: .warning, text: "language=\(p.language) 不在 languages 列表里"))
        }

        if !p.webglRendererDetail.localizedCaseInsensitiveContains(p.platform) {
            // Not an error: ANGLE detail strings vary; kept as a soft note only for desktop-style values.
            if p.webglRendererDetail.contains("NVIDIA") || p.webglRendererDetail.contains("AMD") {
                out.append(.init(level: .error, text: "WebGL 串是桌面 GPU，与 \(p.model) 冲突"))
            }
        }

        if !p.countryScene.isEmpty, p.countryScene != "US" {
            out.append(.init(level: .warning, text: "出口 IP 在 \(p.countryScene)，时区已按 IP 设置，但语言仍是 en-US"))
        }

        return out
    }

    static func score(_ p: MakeProfile) -> Int {
        let list = conflicts(p)
        let errors = list.filter { $0.level == .error }.count
        let warnings = list.count - errors
        return max(0, min(100, 100 - errors * 18 - warnings * 6))
    }
}

enum LockMerge {
    static func apply(from base: MakeProfile, to generated: MakeProfile) -> MakeProfile {
        var out = generated
        let locked = Set(base.locked)
        if locked.contains(MachineSection.identity.rawValue) {
            out.serial = base.serial
            out.ioPlatformUUID = base.ioPlatformUUID
            out.idfv = base.idfv
            out.idfa = base.idfa
            out.openUDID = base.openUDID
            out.bootTime = base.bootTime
            out.uptimeSeconds = base.uptimeSeconds
        }
        if locked.contains(MachineSection.hardware.rawValue) {
            out.rules = base.rules
            out.model = base.model
            out.productType = base.productType
            out.systemVersion = base.systemVersion
            out.platform = base.platform
            out.userAgent = base.userAgent
            out.screenWidth = base.screenWidth
            out.screenHeight = base.screenHeight
            out.availWidth = base.availWidth
            out.availHeight = base.availHeight
            out.devicePixelRatio = base.devicePixelRatio
            out.hardwareConcurrency = base.hardwareConcurrency
            out.deviceMemory = base.deviceMemory
            out.diskTotalGB = base.diskTotalGB
            out.diskFreeGB = base.diskFreeGB
            out.batteryLevel = base.batteryLevel
            out.brightness = base.brightness
            out.volume = base.volume
        }
        if locked.contains(MachineSection.network.rawValue) {
            out.macWLAN = base.macWLAN
            out.ssid = base.ssid
            out.bssid = base.bssid
            out.wifiRSSI = base.wifiRSSI
            out.carrierName = base.carrierName
            out.carrierMCC = base.carrierMCC
            out.carrierMNC = base.carrierMNC
            out.carrierISO = base.carrierISO
        }
        if locked.contains(MachineSection.location.rawValue) {
            out.latitude = base.latitude
            out.longitude = base.longitude
            out.countryScene = base.countryScene
        }
        if locked.contains(MachineSection.locale.rawValue) {
            out.locale = base.locale
            out.language = base.language
            out.languages = base.languages
            out.timezone = base.timezone
        }
        if locked.contains(MachineSection.web.rawValue) {
            out.canvasMode = base.canvasMode
            out.canvasSeed = base.canvasSeed
            out.canvasOffset = base.canvasOffset
            out.webglMode = base.webglMode
            out.webglVendor = base.webglVendor
            out.webglRenderer = base.webglRenderer
            out.webglRendererDetail = base.webglRendererDetail
            out.audioSeed = base.audioSeed
            out.plugins = base.plugins
            out.blockWebRTC = base.blockWebRTC
            out.doNotTrack = base.doNotTrack
            out.maxTouchPoints = base.maxTouchPoints
        }
        if locked.contains(MachineSection.injection.rawValue) {
            out.injectIDFA = base.injectIDFA
            out.idfaKey = base.idfaKey
            out.idfaExtra = base.idfaExtra
        }
        return out
    }
}
