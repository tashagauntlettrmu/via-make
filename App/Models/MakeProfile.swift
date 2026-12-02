import Foundation

struct MakeProfile: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String = "新指纹"
    var updatedAt: Date = Date()
    var pinned: Bool = false
    var ephemeral: Bool = true
    var autoWipeStorage: Bool = true
    var locked: [String] = []
    var rules: RandomRules = RandomRules()

    // identity (Make: SerialNumber / IOPlatformUUID / IDFV / IDFA / OpenUDID)
    var serial: String = MakeProfile.randomSerial()
    var ioPlatformUUID: String = UUID().uuidString
    var idfv: String = UUID().uuidString
    var idfa: String = MakeProfile.randomIDFA()
    var openUDID: String = MakeProfile.randomOpenUDID()
    var caidDisk: String = ""
    var caidMemory: String = ""
    var wyCaid: String = ""
    var bootTime: Date = Date().addingTimeInterval(-86_400 * 2)
    var uptimeSeconds: Int = 172_800
    var deviceInitTime: Date = Date().addingTimeInterval(-86_400 * 30)

    // hardware (Make: mobilegestalt / battery / disk / brightness / volume)
    var model: String = "iPhone 13"
    var productType: String = "iPhone14,5"
    var systemVersion: String = "16.6"
    var diskTotalGB: Int = 128
    var diskFreeGB: Double = 42.5
    var batteryLevel: Int = 76
    var batteryState: String = "unplugged"
    var batteryMah: Int = 3227
    var brightness: Double = 0.62
    var volume: Double = 0.35

    // network (Make: MAC / SSID / BSSID / RSSI / carrier)
    var macWLAN: String = MakeProfile.randomMAC()
    var ssid: String = "CMCC-8f2a"
    var bssid: String = MakeProfile.randomMAC()
    var wifiRSSI: Int = -58
    var carrierName: String = "中国移动"
    var carrierMCC: String = "460"
    var carrierMNC: String = "00"
    var carrierISO: String = "cn"
    var cellID: String = "0"

    // location (Make: Latitude / Longitude / country scene)
    var latitude: Double = 31.2304
    var longitude: Double = 121.4737
    var countryScene: String = "CN"

    // locale (Make: Locale / TimeZone / preferredLanguages)
    var locale: String = "en-US"
    var language: String = "en"
    var languages: [String] = ["en-US", "en"]
    var timezone: String = "America/New_York"

    // web layer
    var userAgent: String = MakeProfile.defaultUA(model: "iPhone", version: "16_6")
    var platform: String = "iPhone"
    var vendor: String = "Apple Computer, Inc."
    var screenWidth: Int = 390
    var screenHeight: Int = 844
    var availWidth: Int = 390
    var availHeight: Int = 844
    var devicePixelRatio: Double = 3
    var colorDepth: Int = 24
    var hardwareConcurrency: Int = 6
    var deviceMemory: Int = 4
    var maxTouchPoints: Int = 5
    var doNotTrack: String? = nil
    var plugins: [String] = [
        "PDF Viewer", "Chrome PDF Viewer", "Chromium PDF Viewer",
        "Microsoft Edge PDF Viewer", "WebKit built-in PDF"
    ]

    var canvasMode: String = "make"      // make | noise | off
    var canvasSeed: Int = 4              // Make requires seed % 4 == 0 to hit pixels
    var canvasOffset: Int = 3
    var webglMode: String = "make"       // make | custom | off
    var webglVendor: String = "Apple Inc."
    var webglRenderer: String = "Apple GPU"
    var webglRendererDetail: String = "Apple GPU"
    var audioSeed: String = "audio"
    var blockWebRTC: Bool = true

    var injectIDFA: Bool = false
    var idfaKey: String = "idfa"
    var idfaExtra: Bool = true

    var uaBrands: [[String]] = []
    var uaMobile: Bool = true
    var uaPlatform: String = ""
    var uaPlatformVersion: String = ""
    var uaModel: String = ""

    var homeURL: String = "https://browserleaks.com/canvas"

    /// Sent as the Accept-Language header; must match navigator.languages or
    /// server-side checks (AdsPower etc.) flag a mismatch.
    var acceptLanguage: String {
        guard !languages.isEmpty else { return language }
        return languages.enumerated().map { index, tag in
            index == 0 ? tag : "\(tag);q=0.\(max(1, 9 - index))"
        }.joined(separator: ",")
    }

    var appVersion: String {
        if let range = userAgent.range(of: "Mozilla/5.0 ") {
            return "5.0 " + String(userAgent[range.upperBound...])
        }
        return userAgent
    }

    static func defaultUA(model: String, version: String) -> String {
        "Mozilla/5.0 (\(model); CPU iPhone OS \(version) like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/\(version.replacingOccurrences(of: "_", with: ".")) Mobile/15E148 Safari/604.1"
    }

    static func randomSerial() -> String {
        let alphabet = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789")
        return String((0..<12).map { _ in alphabet.randomElement()! })
    }

    static func randomIDFA() -> String {
        UUID().uuidString
    }

    static func randomOpenUDID() -> String {
        String((0..<40).map { _ in "0123456789abcdef".randomElement()! })
    }

    static func randomMAC() -> String {
        String((0..<6).map { _ in String(format: "%02x", Int.random(in: 0...255)) }.joined(separator: ":"))
    }
}
