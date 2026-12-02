import Foundation

struct DeviceModel {
    let name: String
    let product: String
    let width: Int
    let height: Int
    let scale: Double
    let cores: Int
    let memory: Int
    let gpu: String
    let maxIOSMajor: Int

    var maxIOS: String { "\(maxIOSMajor)" }
}

enum DeviceCatalog {
    /// iPhone 11 and later only (no iPads, no pre-11 devices).
    static let phones: [DeviceModel] = [
        .init(name: "iPhone 11", product: "iPhone12,1", width: 414, height: 896, scale: 2, cores: 6, memory: 4, gpu: "Apple A13 GPU", maxIOSMajor: 26),
        .init(name: "iPhone 11 Pro", product: "iPhone12,3", width: 375, height: 812, scale: 3, cores: 6, memory: 4, gpu: "Apple A13 GPU", maxIOSMajor: 26),
        .init(name: "iPhone 11 Pro Max", product: "iPhone12,5", width: 414, height: 896, scale: 3, cores: 6, memory: 4, gpu: "Apple A13 GPU", maxIOSMajor: 26),
        .init(name: "iPhone SE 2", product: "iPhone12,8", width: 375, height: 667, scale: 2, cores: 6, memory: 3, gpu: "Apple A13 GPU", maxIOSMajor: 26),
        .init(name: "iPhone 12 Mini", product: "iPhone13,1", width: 375, height: 812, scale: 3, cores: 6, memory: 4, gpu: "Apple A14 GPU", maxIOSMajor: 26),
        .init(name: "iPhone 12", product: "iPhone13,2", width: 390, height: 844, scale: 3, cores: 6, memory: 4, gpu: "Apple A14 GPU", maxIOSMajor: 26),
        .init(name: "iPhone 12 Pro", product: "iPhone13,3", width: 390, height: 844, scale: 3, cores: 6, memory: 6, gpu: "Apple A14 GPU", maxIOSMajor: 26),
        .init(name: "iPhone 12 Pro Max", product: "iPhone13,4", width: 428, height: 926, scale: 3, cores: 6, memory: 6, gpu: "Apple A14 GPU", maxIOSMajor: 26),
        .init(name: "iPhone 13 Mini", product: "iPhone14,4", width: 375, height: 812, scale: 3, cores: 6, memory: 4, gpu: "Apple A15 GPU", maxIOSMajor: 26),
        .init(name: "iPhone 13", product: "iPhone14,5", width: 390, height: 844, scale: 3, cores: 6, memory: 4, gpu: "Apple A15 GPU", maxIOSMajor: 26),
        .init(name: "iPhone 13 Pro", product: "iPhone14,2", width: 390, height: 844, scale: 3, cores: 6, memory: 6, gpu: "Apple A15 GPU", maxIOSMajor: 26),
        .init(name: "iPhone 13 Pro Max", product: "iPhone14,3", width: 428, height: 926, scale: 3, cores: 6, memory: 6, gpu: "Apple A15 GPU", maxIOSMajor: 26),
        .init(name: "iPhone 14", product: "iPhone14,7", width: 390, height: 844, scale: 3, cores: 6, memory: 6, gpu: "Apple A15 GPU", maxIOSMajor: 26),
        .init(name: "iPhone 14 Plus", product: "iPhone14,8", width: 428, height: 926, scale: 3, cores: 6, memory: 6, gpu: "Apple A15 GPU", maxIOSMajor: 26),
        .init(name: "iPhone 14 Pro", product: "iPhone15,2", width: 393, height: 852, scale: 3, cores: 6, memory: 6, gpu: "Apple A16 GPU", maxIOSMajor: 26),
        .init(name: "iPhone 14 Pro Max", product: "iPhone15,3", width: 430, height: 932, scale: 3, cores: 6, memory: 6, gpu: "Apple A16 GPU", maxIOSMajor: 26),
        .init(name: "iPhone 15", product: "iPhone15,4", width: 393, height: 852, scale: 3, cores: 6, memory: 6, gpu: "Apple A16 GPU", maxIOSMajor: 26),
        .init(name: "iPhone 15 Plus", product: "iPhone15,5", width: 430, height: 932, scale: 3, cores: 6, memory: 6, gpu: "Apple A16 GPU", maxIOSMajor: 26),
        .init(name: "iPhone 15 Pro", product: "iPhone16,1", width: 393, height: 852, scale: 3, cores: 6, memory: 8, gpu: "Apple A17 Pro GPU", maxIOSMajor: 26),
        .init(name: "iPhone 15 Pro Max", product: "iPhone16,2", width: 430, height: 932, scale: 3, cores: 6, memory: 8, gpu: "Apple A17 Pro GPU", maxIOSMajor: 26),
        .init(name: "iPhone 16", product: "iPhone17,3", width: 393, height: 852, scale: 3, cores: 6, memory: 8, gpu: "Apple A18 GPU", maxIOSMajor: 26),
        .init(name: "iPhone 16 Plus", product: "iPhone17,4", width: 430, height: 932, scale: 3, cores: 6, memory: 8, gpu: "Apple A18 GPU", maxIOSMajor: 26),
        .init(name: "iPhone 16 Pro", product: "iPhone17,1", width: 402, height: 874, scale: 3, cores: 6, memory: 8, gpu: "Apple A18 Pro GPU", maxIOSMajor: 26),
        .init(name: "iPhone 16 Pro Max", product: "iPhone17,2", width: 440, height: 956, scale: 3, cores: 6, memory: 8, gpu: "Apple A18 Pro GPU", maxIOSMajor: 26),
        .init(name: "iPhone 16e", product: "iPhone17,5", width: 390, height: 844, scale: 3, cores: 6, memory: 8, gpu: "Apple A18 GPU", maxIOSMajor: 26),
        .init(name: "iPhone Air", product: "iPhone18,1", width: 420, height: 912, scale: 3, cores: 6, memory: 8, gpu: "Apple A19 Pro GPU", maxIOSMajor: 27),
        .init(name: "iPhone 17", product: "iPhone18,2", width: 402, height: 874, scale: 3, cores: 6, memory: 8, gpu: "Apple A19 GPU", maxIOSMajor: 27),
        .init(name: "iPhone 17 Pro", product: "iPhone18,3", width: 402, height: 874, scale: 3, cores: 6, memory: 12, gpu: "Apple A19 Pro GPU", maxIOSMajor: 27),
        .init(name: "iPhone 17 Pro Max", product: "iPhone18,4", width: 440, height: 956, scale: 3, cores: 6, memory: 12, gpu: "Apple A19 Pro GPU", maxIOSMajor: 27),
        .init(name: "iPhone 17e", product: "iPhone18,5", width: 390, height: 844, scale: 3, cores: 6, memory: 8, gpu: "Apple A19 GPU", maxIOSMajor: 27),
        .init(name: "iPhone 18 Pro", product: "iPhone19,1", width: 402, height: 874, scale: 3, cores: 6, memory: 12, gpu: "Apple A20 Pro GPU", maxIOSMajor: 27),
        .init(name: "iPhone 18 Pro Max", product: "iPhone19,2", width: 440, height: 956, scale: 3, cores: 6, memory: 12, gpu: "Apple A20 Pro GPU", maxIOSMajor: 27),
        .init(name: "iPhone Duo", product: "iPhone19,9", width: 402, height: 874, scale: 3, cores: 6, memory: 12, gpu: "Apple A20 GPU", maxIOSMajor: 27),
    ]

    static var modelNames: [String] { phones.map { $0.name } }

    static func model(named name: String) -> DeviceModel? {
        phones.first { $0.name == name }
    }

    /// Make 3.3.5 version list, restricted to iOS 16 and newer.
    static let versions: [String] = {
        guard let url = Bundle.main.url(forResource: "versions", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let list = try? JSONDecoder().decode([String].self, from: data) else {
            return ["16.0", "16.6", "17.5", "18.6"]
        }
        return list.filter { Int($0.split(separator: ".").first ?? "0") ?? 0 >= 16 }
    }()

    static let timezones: [String] = [
        "America/New_York",
        "America/Chicago",
        "America/Denver",
        "America/Phoenix",
        "America/Los_Angeles",
        "America/Anchorage",
        "Pacific/Honolulu"
    ]

    static let carriers: [(name: String, mcc: String, mnc: String)] = [
        ("Verizon", "311", "480"),
        ("AT&T", "310", "410"),
        ("T-Mobile", "310", "260"),
        ("US Cellular", "311", "580")
    ]

    static let wifiNames: [String] = [
        "Xfinity WiFi", "SpectrumWiFi", "NETGEAR57", "Linksys04062",
        "ATT-WIFI-2A4F", "Verizon_5G_HOME", "HOME-9C31", "TP-Link_8F2A"
    ]

    static let locales: [String] = ["en-US"]

    static func locale(for timezone: String) -> (locale: String, language: String) {
        ("en-US", "en")
    }

    static func language(for locale: String) -> String {
        String(locale.split(separator: "-").first ?? "en")
    }
}
