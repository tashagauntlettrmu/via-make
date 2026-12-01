import Foundation

/// User-defined pools. Empty pool = "all available", matching Make's behaviour
/// of letting the operator restrict which models / versions may be rolled.
struct RandomRules: Codable, Hashable {
    var modelPool: [String] = []
    var versionPool: [String] = []
    var timezonePool: [String] = []
    var canvasSeedMin: Int = 0
    var canvasSeedMax: Int = 252

    var models: [String] {
        modelPool.isEmpty ? DeviceCatalog.modelNames : modelPool.filter { DeviceCatalog.model(named: $0) != nil }
    }

    var timezones: [String] {
        timezonePool.isEmpty ? DeviceCatalog.timezones : timezonePool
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
