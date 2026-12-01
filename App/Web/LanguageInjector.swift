import Foundation

/// Prevents a navigation loop when the platform refuses to keep our
/// Accept-Language header: each URL may be rewritten at most once.
final class LanguageInjector {
    static let shared = LanguageInjector()

    private let lock = NSLock()
    private var inFlight: Set<String> = []

    func shouldRewrite(_ key: String) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        if inFlight.contains(key) { return false }
        inFlight.insert(key)
        return true
    }

    func finish(_ key: String) {
        lock.lock()
        inFlight.remove(key)
        lock.unlock()
    }
}
