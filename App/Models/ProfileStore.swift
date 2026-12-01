import Foundation
import Combine

@MainActor
final class ProfileStore: ObservableObject {
    @Published private(set) var profiles: [MakeProfile] = []
    @Published var selectedID: UUID?

    private let fileURL: URL
    private let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        e.dateEncodingStrategy = .iso8601
        return e
    }()
    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    init() {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
        fileURL = support.appendingPathComponent("makeprofiles.json")
        load()
        if let current = selected, current.ephemeral {
            regenerateSelected()
        }
    }

    var selected: MakeProfile? {
        profiles.first { $0.id == selectedID }
    }

    func add(_ profile: MakeProfile) {
        profiles.append(profile)
        selectedID = profile.id
        save()
    }

    func update(_ profile: MakeProfile) {
        guard let index = profiles.firstIndex(where: { $0.id == profile.id }) else { return }
        var next = profile
        next.updatedAt = Date()
        profiles[index] = next
        save()
    }

    func delete(id: UUID) {
        profiles.removeAll { $0.id == id }
        if selectedID == id { selectedID = profiles.first?.id }
        save()
    }

    func newRandom() {
        add(ProfileGenerator.generate(rules: selected?.rules ?? RandomRules()))
    }

    /// New fingerprint on every cold start; locked sections survive.
    func regenerateSelected() {
        regenerateSelected(geo: nil)
    }

    /// "Follow IP": resolve the exit IP first, then roll the rest around it.
    func regenerateSelectedFollowingIP() async {
        guard let base = selected else { return }
        let geo = base.rules.followIP ? await IPLocator.locate(offsetKm: base.rules.ipOffsetKm) : nil
        regenerateSelected(geo: geo)
    }

    private func regenerateSelected(geo: GeoFix?) {
        guard let base = selected else { return }
        var fresh = LockMerge.apply(from: base, to: ProfileGenerator.generate(rules: base.rules, geo: geo))
        fresh.id = base.id
        fresh.name = base.name
        fresh.pinned = base.pinned
        fresh.ephemeral = base.ephemeral
        fresh.locked = base.locked
        update(fresh)
    }

    private func load() {
        if let data = try? Data(contentsOf: fileURL) {
            if let decoded = try? decoder.decode([MakeProfile].self, from: data), !decoded.isEmpty {
                profiles = decoded
                selectedID = decoded.first?.id
                return
            }
            if let migrated = migrate(data), !migrated.isEmpty {
                profiles = migrated
                selectedID = migrated.first?.id
                save()
                return
            }
        }
        profiles = [ProfileGenerator.generate(name: "初始指纹")]
        selectedID = profiles.first?.id
        save()
    }

    /// Profiles written by older builds lack `ephemeral` / `locked`.
    /// Fill the defaults and retry instead of dropping the user's setup.
    private func migrate(_ data: Data) -> [MakeProfile]? {
        guard var array = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { return nil }
        for index in array.indices {
            if array[index]["ephemeral"] == nil { array[index]["ephemeral"] = true }
            if array[index]["autoWipeStorage"] == nil { array[index]["autoWipeStorage"] = true }
            if array[index]["locked"] == nil { array[index]["locked"] = [String]() }
            if array[index]["rules"] == nil {
                array[index]["rules"] = [
                    "modelPool": [String](),
                    "versionPool": [String](),
                    "timezonePool": [String](),
                    "canvasSeedMin": 0,
                    "canvasSeedMax": 252
                ]
            }
        }
        guard let patched = try? JSONSerialization.data(withJSONObject: array) else { return nil }
        return try? decoder.decode([MakeProfile].self, from: patched)
    }

    private func save() {
        guard let data = try? encoder.encode(profiles) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
