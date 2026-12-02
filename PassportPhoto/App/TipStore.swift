import Foundation
import Observation

/// Remembers which tips were dismissed and whether tips are on at all.
@MainActor
@Observable
final class TipStore {
    private static let enabledKey = "tips.enabled"
    private static let dismissedKey = "tips.dismissed"

    private let defaults: UserDefaults

    var tipsEnabled: Bool {
        didSet { defaults.set(tipsEnabled, forKey: Self.enabledKey) }
    }

    private(set) var dismissed: Set<String>

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        tipsEnabled = defaults.object(forKey: Self.enabledKey) as? Bool ?? AppConfig.tipsEnabledByDefault
        dismissed = Set(defaults.stringArray(forKey: Self.dismissedKey) ?? [])
    }

    func shouldShow(_ tip: AppTip) -> Bool {
        tipsEnabled && !dismissed.contains(tip.id)
    }

    func dismiss(_ tip: AppTip) {
        dismissed.insert(tip.id)
        defaults.set(Array(dismissed), forKey: Self.dismissedKey)
    }

    /// Shows every tip again.
    func reset() {
        dismissed = []
        tipsEnabled = true
        defaults.removeObject(forKey: Self.dismissedKey)
    }
}
