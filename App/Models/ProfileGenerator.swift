import Foundation

enum ProfileGenerator {
    /// Rolls a new fingerprint inside the pools defined by `rules`.
    /// Every value is coherent: version is capped by the model's last supported
    /// iOS, language follows the rolled timezone.
    static func generate(rules: RandomRules = RandomRules(), name: String? = nil, geo: GeoFix? = nil) -> MakeProfile {
        let modelNames = rules.models
        let pickedName = modelNames.randomElement() ?? "iPhone 13"
        let device = DeviceCatalog.model(named: pickedName) ?? DeviceCatalog.phones[0]

        let versions = rules.versions(for: device)
        let version = versions.randomElement() ?? "18.6"
        let timezone = geo?.timezone ?? rules.timezones.randomElement() ?? "America/New_York"
        let region = DeviceCatalog.locale(for: timezone)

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
        p.platform = "iPhone"
        p.userAgent = MakeProfile.defaultUA(
            model: "iPhone",
            version: version.replacingOccurrences(of: ".", with: "_")
        )
        p.locale = region.locale
        p.language = region.language
        p.languages = [region.locale, region.language]
        p.timezone = timezone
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
        let carrierName = rules.carriers.randomElement() ?? "Verizon"
        let carrier = DeviceCatalog.carriers.first { $0.name == carrierName } ?? DeviceCatalog.carriers[0]
        p.carrierName = carrier.name
        p.carrierMCC = carrier.mcc
        p.carrierMNC = carrier.mnc
        p.carrierISO = "us"
        p.ssid = rules.wifiNames.randomElement() ?? "Xfinity WiFi"
        if let geo {
            p.latitude = geo.latitude
            p.longitude = geo.longitude
            p.countryScene = geo.countryCode
        } else {
            p.latitude = 40.7128 + Double.random(in: -0.15...0.15)
            p.longitude = -74.0060 + Double.random(in: -0.18...0.18)
            p.countryScene = "US"
        }

        let seedStep = 4
        let low = (rules.seedRange.lowerBound / seedStep) * seedStep
        let high = (rules.seedRange.upperBound / seedStep) * seedStep
        let steps = max(1, (max(low, high) - low) / seedStep + 1)
        p.canvasSeed = low + Int.random(in: 0..<steps) * seedStep
        p.canvasOffset = Int.random(in: 1...9)
        p.audioSeed = UUID().uuidString
        p.webglVendor = "Apple Inc."
        p.webglRenderer = "Apple GPU"
        p.webglRendererDetail = device.gpu
        p.rules = rules
        p.updatedAt = Date()
        return p
    }
}
