import Foundation

enum ProfileGenerator {
    static func generate(name: String? = nil) -> MakeProfile {
        let isPad = Int.random(in: 0..<10) < 2
        let device = (isPad ? DeviceCatalog.pads : DeviceCatalog.phones).randomElement()!
        let version = DeviceCatalog.versions.randomElement()!
        let tz = DeviceCatalog.timezones.randomElement()!
        let locale = Array(DeviceCatalog.localeLanguage.keys).sorted().randomElement()!
        let lang = DeviceCatalog.localeLanguage[locale] ?? "en"

        var p = MakeProfile()
        p.name = name ?? "\(device.name) · iOS \(version)"
        p.model = device.name
        p.productType = device.product
        p.systemVersion = version
        p.screenWidth = device.width
        p.screenHeight = device.height
        p.availWidth = device.width
        p.availHeight = device.height
        p.devicePixelRatio = device.scale
        p.hardwareConcurrency = device.cores
        p.deviceMemory = device.memory
        p.platform = isPad ? "iPad" : "iPhone"
        p.userAgent = MakeProfile.defaultUA(
            model: isPad ? "iPad" : "iPhone",
            version: version.replacingOccurrences(of: ".", with: "_")
        )
        p.locale = locale
        p.language = lang
        p.languages = [locale, lang]
        p.timezone = tz
        p.bootTime = Date().addingTimeInterval(-Double(Int.random(in: 3_600...259_200)))
        p.uptimeSeconds = Int(Date().timeIntervalSince(p.bootTime))
        p.batteryLevel = Int.random(in: 12...98)
        p.batteryState = ["unplugged", "charging", "full"].randomElement()!
        p.brightness = Double(Int.random(in: 25...95)) / 100
        p.volume = Double(Int.random(in: 10...80)) / 100
        p.diskTotalGB = [64, 128, 256, 512].randomElement()!
        p.diskFreeGB = Double(Int.random(in: 8...60)) + 0.5
        p.serial = MakeProfile.randomSerial()
        p.ioPlatformUUID = UUID().uuidString
        p.idfv = UUID().uuidString
        p.idfa = MakeProfile.randomIDFA()
        p.openUDID = MakeProfile.randomOpenUDID()
        p.macWLAN = MakeProfile.randomMAC()
        p.bssid = MakeProfile.randomMAC()
        p.wifiRSSI = Int.random(in: -78 ... -42)
        p.canvasSeed = [4, 8, 12, 16, 20, 24, 28, 32].randomElement()!
        p.canvasOffset = Int.random(in: 1...9)
        p.audioSeed = UUID().uuidString
        p.webglRendererDetail = isPad ? "Apple A12Z GPU" : "Apple A15 GPU"
        p.updatedAt = Date()
        return p
    }
}
