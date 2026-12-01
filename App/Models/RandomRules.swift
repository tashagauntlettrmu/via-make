import Foundation

/// User-defined pools. Empty pool = "all available", matching Make's behaviour
/// of letting the operator restrict which models / versions may be rolled.
struct RandomRules: Codable, Hashable {
    var modelPool: [String] = []
    var versionPool: [String] = []
    var timezonePool: [String] = []
    var carrierPool: [String] = []
    var wifiPool: [String] = []
    var canvasSeedMin: Int = 0
    var canvasSeedMax: Int = 252
    var followIP: Bool = false
    var ipOffsetKm: Int = 15

    init() {}

    enum CodingKeys: String, CodingKey {
        case modelPool, versionPool, timezonePool, carrierPool, wifiPool
        case canvasSeedMin, canvasSeedMax, followIP, ipOffsetKm
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        modelPool = try c.decodeIfPresent([String].self, forKey: .modelPool) ?? []
        versionPool = try c.decodeIfPresent([String].self, forKey: .versionPool) ?? []
        timezonePool = try c.decodeIfPresent([String].self, forKey: .timezonePool) ?? []
        carrierPool = try c.decodeIfPresent([String].self, forKey: .carrierPool) ?? []
        wifiPool = try c.decodeIfPresent([String].self, forKey: .wifiPool) ?? []
        canvasSeedMin = try c.decodeIfPresent(Int.self, forKey: .canvasSeedMin) ?? 0
        canvasSeedMax = try c.decodeIfPresent(Int.self, forKey: .canvasSeedMax) ?? 252
        followIP = try c.decodeIfPresent(Bool.self, forKey: .followIP) ?? false
        ipOffsetKm = try c.decodeIfPresent(Int.self, forKey: .ipOffsetKm) ?? 15
    }

    var models: [String] {
        modelPool.isEmpty ? DeviceCatalog.modelNames : modelPool.filter { DeviceCatalog.model(named: $0) != nil }
    }

    var timezones: [String] {
        timezonePool.isEmpty ? DeviceCatalog.timezones : timezonePool
    }

    var carriers: [String] {
        carrierPool.isEmpty ? DeviceCatalog.carriers.map { $0.name } : carrierPool
    }

    var wifiNames: [String] {
        wifiPool.isEmpty ? DeviceCatalog.wifiNames : wifiPool
    }

    func versions(for device: DeviceModel) -> [String] {
        let pool = versionPool.isEmpty ? DeviceCatalog.versions : versionPool
        let filtered = pool.filter { RandomRules.major(of: $0) <= device.maxIOSMajor }
        return filtered.isEmpty ? [String(device.maxIOSMajor) + ".0"] : filtered
    }

    var seedRange: ClosedRange<Int> {
        let low = max(0, min(252, canvasSeedMin))
        let high = max(low, min(252, canvasSeedMax))
        return low...high
    }

    static func major(of version: String) -> Int {
        Int(version.split(separator: ".").first ?? "0") ?? 0
    }
}
