import Foundation
import WebKit
import Combine

@MainActor
final class BrowserTab: Identifiable, ObservableObject {
    let id = UUID()
    let controller: BrowserController
    @Published var lastTitle: String = "新标签"

    init(profile: MakeProfile, pool: WKProcessPool) {
        controller = BrowserController(profile: profile, pool: pool)
    }
}

@MainActor
final class TabStore: ObservableObject {
    @Published private(set) var tabs: [BrowserTab] = []
    @Published var selectedID: UUID?

    private let pool = WKProcessPool()
    private(set) var profile: MakeProfile?

    var current: BrowserTab? {
        tabs.first { $0.id == selectedID } ?? tabs.first
    }

    func reset(with profile: MakeProfile) {
        self.profile = profile
        tabs.removeAll()
        selectedID = nil
        newTab()
    }

    func newTab() {
        guard let profile else { return }
        let tab = BrowserTab(profile: profile, pool: pool)
        tabs.append(tab)
        selectedID = tab.id
    }

    func close(_ id: UUID) {
        tabs.removeAll { $0.id == id }
        if selectedID == id { selectedID = tabs.last?.id }
        if tabs.isEmpty { newTab() }
    }
}
