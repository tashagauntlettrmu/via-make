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
    /// Full iPhone list mirrored from Make 3.3.5 model.plist (phones only, no iPads).
    static let phones: [DeviceModel] = [
        .init(name: "iPhone 4", product: "iPhone3,1", width: 320, height: 480, scale: 2, cores: 1, memory: 1, gpu: "Apple A4 GPU", maxIOSMajor: 7),
        .init(name: "iPhone 4s", product: "iPhone4,1", width: 320, height: 480, scale: 2, cores: 2, memory: 1, gpu: "Apple A5 GPU", maxIOSMajor: 9),
        .init(name: "iPhone 5", product: "iPhone5,1", width: 320, height: 568, scale: 2, cores: 2, memory: 1, gpu: "Apple A6 GPU", maxIOSMajor: 10),
        .init(name: "iPhone 5c", product: "iPhone5,3", width: 320, height: 568, scale: 2, cores: 2, memory: 1, gpu: "Apple A6 GPU", maxIOSMajor: 10),
        .init(name: "iPhone 5s", product: "iPhone6,1", width: 320, height: 568, scale: 2, cores: 2, memory: 1, gpu: "Apple A7 GPU", maxIOSMajor: 12),
        .init(name: "iPhone 6", product: "iPhone7,2", width: 375, height: 667, scale: 2, cores: 2, memory: 1, gpu: "Apple A8 GPU", maxIOSMajor: 12),
        .init(name: "iPhone 6 Plus", product: "iPhone7,1", width: 414, height: 736, scale: 3, cores: 2, memory: 1, gpu: "Apple A8 GPU", maxIOSMajor: 12),
        .init(name: "iPhone 6s", product: "iPhone8,1", width: 375, height: 667, scale: 2, cores: 2, memory: 2, gpu: "Apple A9 GPU", maxIOSMajor: 15),
        .init(name: "iPhone 6s Plus", product: "iPhone8,2", width: 414, height: 736, scale: 3, cores: 2, memory: 2, gpu: "Apple A9 GPU", maxIOSMajor: 15),
        .init(name: "iPhone SE", product: "iPhone8,4", width: 320, height: 568, scale: 2, cores: 2, memory: 2, gpu: "Apple A9 GPU", maxIOSMajor: 15),
        .init(name: "iPhone 7", product: "iPhone9,1", width: 375, height: 667, scale: 2, cores: 4, memory: 2, gpu: "Apple A10 GPU", maxIOSMajor: 15),
        .init(name: "iPhone 7 Plus", product: "iPhone9,2", width: 414, height: 736, scale: 3, cores: 4, memory: 3, gpu: "Apple A10 GPU", maxIOSMajor: 15),
        .init(name: "iPhone 8", product: "iPhone10,1", width: 375, height: 667, scale: 2, cores: 6, memory: 2, gpu: "Apple A11 GPU", maxIOSMajor: 16),
        .init(name: "iPhone 8 Plus", product: "iPhone10,2", width: 414, height: 736, scale: 3, cores: 6, memory: 3, gpu: "Apple A11 GPU", maxIOSMajor: 16),
        .init(name: "iPhone X", product: "iPhone10,3", width: 375, height: 812, scale: 3, cores: 6, memory: 3, gpu: "Apple A11 GPU", maxIOSMajor: 16),
        .init(name: "iPhone Xr", product: "iPhone11,8", width: 414, height: 896, scale: 2, cores: 6, memory: 3, gpu: "Apple A12 GPU", maxIOSMajor: 18),
        .init(name: "iPhone Xs", product: "iPhone11,2", width: 375, height: 812, scale: 3, cores: 6, memory: 4, gpu: "Apple A12 GPU", maxIOSMajor: 18),
        .init(name: "iPhone Xs Max", product: "iPhone11,6", width: 414, height: 896, scale: 3, cores: 6, memory: 4, gpu: "Apple A12 GPU", maxIOSMajor: 18),
        .init(name: "iPhone 11", product: "iPhone12,1", width: 414, height: 896, scale: 2, cores: 6, memory: 4, gpu: "Apple A13 GPU", maxIOSMajor: 18),
        .init(name: "iPhone 11 Pro", product: "iPhone12,3", width: 375, height: 812, scale: 3, cores: 6, memory: 4, gpu: "Apple A13 GPU", maxIOSMajor: 18),
        .init(name: "iPhone 11 Pro Max", product: "iPhone12,5", width: 414, height: 896, scale: 3, cores: 6, memory: 4, gpu: "Apple A13 GPU", maxIOSMajor: 18),
        .init(name: "iPhone SE 2", product: "iPhone12,8", width: 375, height: 667, scale: 2, cores: 6, memory: 3, gpu: "Apple A13 GPU", maxIOSMajor: 18),
        .init(name: "iPhone 12 Mini", product: "iPhone13,1", width: 375, height: 812, scale: 3, cores: 6, memory: 4, gpu: "Apple A14 GPU", maxIOSMajor: 18),
        .init(name: "iPhone 12", product: "iPhone13,2", width: 390, height: 844, scale: 3, cores: 6, memory: 4, gpu: "Apple A14 GPU", maxIOSMajor: 18),
        .init(name: "iPhone 12 Pro", product: "iPhone13,3", width: 390, height: 844, scale: 3, cores: 6, memory: 6, gpu: "Apple A14 GPU", maxIOSMajor: 18),
        .init(name: "iPhone 12 Pro Max", product: "iPhone13,4", width: 428, height: 926, scale: 3, cores: 6, memory: 6, gpu: "Apple A14 GPU", maxIOSMajor: 18),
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

    /// Versions shipped in Make 3.3.5 systemVersion.plist, bundled as resource.
    static let versions: [String] = {
        guard let url = Bundle.main.url(forResource: "versions", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let list = try? JSONDecoder().decode([String].self, from: data) else {
            return ["15.0", "16.6", "17.5", "18.6"]
        }
        return list
    }()

    static let timezones: [String] = [
        "America/New_York",
        "America/Chicago",
        "America/Denver",
        "America/Los_Angeles",
        "America/Sao_Paulo",
        "Europe/London",
        "Europe/Berlin",
        "Europe/Paris",
        "Europe/Moscow",
        "Asia/Dubai",
        "Asia/Kolkata",
        "Asia/Shanghai",
        "Asia/Tokyo",
        "Asia/Seoul",
        "Asia/Singapore",
        "Australia/Sydney",
    ]

    static let locales: [String] = [
        "en-US",
        "en-GB",
        "en-AU",
        "en-IN",
        "en-SG",
        "ja-JP",
        "zh-CN",
        "zh-TW",
        "ko-KR",
        "de-DE",
        "fr-FR",
        "es-ES",
        "pt-BR",
        "ru-RU",
        "ar-AE",
        "it-IT",
    ]

    static func locale(for timezone: String) -> (locale: String, language: String) {
        if timezone.hasPrefix("Asia/Seoul") { return ("ko-KR", "ko") }
        if timezone.hasPrefix("Asia/Tokyo") { return ("ja-JP", "ja") }
        if timezone.hasPrefix("Asia/Shanghai") { return ("zh-CN", "zh") }
        if timezone.hasPrefix("Asia/Taipei") { return ("zh-TW", "zh") }
        if timezone.hasPrefix("Asia/Kolkata") { return ("en-IN", "en") }
        if timezone.hasPrefix("Asia/Dubai") { return ("ar-AE", "ar") }
        if timezone.hasPrefix("Asia/Singapore") { return ("en-SG", "en") }
        if timezone.hasPrefix("Australia/") { return ("en-AU", "en") }
        if timezone.hasPrefix("Europe/London") { return ("en-GB", "en") }
        if timezone.hasPrefix("Europe/Berlin") { return ("de-DE", "de") }
        if timezone.hasPrefix("Europe/Paris") { return ("fr-FR", "fr") }
        if timezone.hasPrefix("Europe/Moscow") { return ("ru-RU", "ru") }
        if timezone.hasPrefix("America/Sao_Paulo") { return ("pt-BR", "pt") }
        return ("en-US", "en")
    }

    static func language(for locale: String) -> String {
        String(locale.split(separator: "-").first ?? "en")
    }
}
