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
}

enum DeviceCatalog {
    // Launch-day screen points per model; enough spread for coherent identities.
    static let phones: [DeviceModel] = [
        .init(name: "iPhone 14 Pro", product: "iPhone15,2", width: 393, height: 852, scale: 3, cores: 6, memory: 6, gpu: "Apple A16 GPU"),
        .init(name: "iPhone 14 Pro Max", product: "iPhone15,3", width: 430, height: 932, scale: 3, cores: 6, memory: 6, gpu: "Apple A16 GPU"),
        .init(name: "iPhone 14", product: "iPhone14,7", width: 390, height: 844, scale: 3, cores: 6, memory: 6, gpu: "Apple A15 GPU"),
        .init(name: "iPhone 13", product: "iPhone14,5", width: 390, height: 844, scale: 3, cores: 6, memory: 4, gpu: "Apple A15 GPU"),
        .init(name: "iPhone 13 mini", product: "iPhone14,4", width: 375, height: 812, scale: 3, cores: 6, memory: 4, gpu: "Apple A15 GPU"),
        .init(name: "iPhone 12", product: "iPhone13,2", width: 390, height: 844, scale: 3, cores: 6, memory: 4, gpu: "Apple A14 GPU"),
        .init(name: "iPhone SE (3rd)", product: "iPhone14,6", width: 375, height: 667, scale: 2, cores: 6, memory: 4, gpu: "Apple A15 GPU"),
        .init(name: "iPhone 11", product: "iPhone12,1", width: 414, height: 896, scale: 2, cores: 6, memory: 4, gpu: "Apple A13 GPU"),
        .init(name: "iPhone XR", product: "iPhone11,8", width: 414, height: 896, scale: 2, cores: 6, memory: 3, gpu: "Apple A12 GPU"),
        .init(name: "iPhone 8", product: "iPhone10,1", width: 375, height: 667, scale: 2, cores: 6, memory: 2, gpu: "Apple A11 GPU")
    ]

    static let pads: [DeviceModel] = [
        .init(name: "iPad Pro 12.9", product: "iPad13,8", width: 1024, height: 1366, scale: 2, cores: 8, memory: 8, gpu: "Apple M1 GPU"),
        .init(name: "iPad Air 5", product: "iPad13,16", width: 820, height: 1180, scale: 2, cores: 8, memory: 8, gpu: "Apple M1 GPU"),
        .init(name: "iPad mini 6", product: "iPad14,1", width: 744, height: 1133, scale: 2, cores: 6, memory: 4, gpu: "Apple A15 GPU")
    ]

    static let versions: [String] = [
        "15.0", "15.1", "15.2", "15.3.1", "15.4.1", "15.5", "15.6.1",
        "16.0", "16.1.1", "16.2", "16.3.1", "16.4.1", "16.5", "16.6", "16.6.1"
    ]

    static let timezones: [String] = [
        "America/New_York", "America/Chicago", "America/Denver", "America/Los_Angeles",
        "America/Sao_Paulo", "Europe/London", "Europe/Berlin", "Europe/Paris",
        "Europe/Moscow", "Asia/Dubai", "Asia/Kolkata", "Asia/Shanghai",
        "Asia/Tokyo", "Asia/Singapore", "Australia/Sydney"
    ]

    static let localeLanguage: [String: String] = [
        "en-US": "en", "en-GB": "en", "ja-JP": "ja", "zh-CN": "zh", "zh-TW": "zh",
        "ko-KR": "ko", "de-DE": "de", "fr-FR": "fr", "es-ES": "es", "pt-BR": "pt",
        "ru-RU": "ru", "ar-AE": "ar", "it-IT": "it"
    ]

    /// Language must follow the timezone, otherwise the profile contradicts itself.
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
}
