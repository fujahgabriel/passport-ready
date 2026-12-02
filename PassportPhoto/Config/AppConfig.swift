import CoreGraphics
import Foundation

/// ✏️ App-wide settings for forks and white-label builds.
///
/// - App name, bundle id, team: `Configs/Base.xcconfig`
/// - Colours: `DS.Brand` in `DesignSystem/Tokens.swift`
/// - Countries & documents: `Resources/specs.json`
/// - Tips & guide text: `Content/`
///
/// See docs/CUSTOMIZING.md for a walkthrough.
enum AppConfig {
    /// Display name from the build settings (APP_DISPLAY_NAME).
    static let appName = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "Passport Photo"

    // MARK: Documents

    /// Spec selected on first launch. Must match an `id` in specs.json.
    static let defaultSpecID = "us-passport"

    /// Shown at the top of the size picker.
    static let popularSpecIDs = ["us-passport", "gb-passport", "schengen-visa", "ca-passport", "in-passport", "ng-passport"]

    // MARK: Features

    /// On-device background replacement. Turn off to keep photos exactly as taken.
    static let enableBackgroundReplacement = true

    /// Background colours offered in the editor, in order.
    static let backgroundOptions: [BackgroundOption] = BackgroundOption.allCases

    /// Show the introduction on first launch.
    static let showOnboarding = true

    /// Tip cards are on by default; people can turn them off in Settings.
    static let tipsEnabledByDefault = true

    // MARK: Output

    /// Paper sizes offered for print sheets, in order. The first is the default.
    static let paperSizes: [PaperSize] = [.fourBySix, .tenByFifteen, .fiveBySeven, .a4, .letter]

    /// Resolution for print sheets and print-ready photos.
    static let printDPI: CGFloat = 300

    /// Resolution for digital files when a spec doesn't set an exact pixel size.
    static let digitalDPI: CGFloat = 600

    // MARK: Links

    /// Shown in Settings → About. Point this at your fork.
    static let sourceCodeURL = URL(string: "https://github.com/passport-photo/passport-photo-ios")!
    static let reportIssueURL = URL(string: "https://github.com/passport-photo/passport-photo-ios/issues/new/choose")!
}
