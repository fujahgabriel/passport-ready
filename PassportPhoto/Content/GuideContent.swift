import Foundation

struct GuideTip: Identifiable {
    let id = UUID()
    let symbol: String
    let title: String
    let detail: String
    var isDont = false
}

struct GuideSection: Identifiable {
    let id = UUID()
    let title: String
    let tips: [GuideTip]
}

/// ✏️ Text for the Photo guide screen. Edit freely; the layout adapts.
enum GuideContent {
    static let sections: [GuideSection] = [
        GuideSection(title: "Set up", tips: [
            GuideTip(symbol: "rectangle.portrait", title: "Plain, light wall",
                     detail: "Stand about half a metre in front of it. No patterns, doors or objects behind you."),
            GuideTip(symbol: "sun.max", title: "Soft, even light",
                     detail: "Face a window or a soft lamp. Avoid overhead light that puts shadows under your eyes."),
            GuideTip(symbol: "person.2", title: "Ask someone to help",
                     detail: "Use the back camera at eye level, 1–1.5 m away. Close-up selfies distort your features."),
        ]),
        GuideSection(title: "Pose", tips: [
            GuideTip(symbol: "face.smiling", title: "Neutral expression",
                     detail: "Mouth closed, both eyes open and looking straight at the camera."),
            GuideTip(symbol: "level", title: "Head straight",
                     detail: "Keep your head level, shoulders square and face centred in the oval."),
            GuideTip(symbol: "eye", title: "Face fully visible",
                     detail: "Push hair away from your eyes and face. Ears visible where the country requires it."),
        ]),
        GuideSection(title: "Avoid", tips: [
            GuideTip(symbol: "eyeglasses", title: "Glasses",
                     detail: "Many countries no longer accept them. Remove them unless medically necessary.", isDont: true),
            GuideTip(symbol: "hat.widebrim", title: "Hats and head coverings",
                     detail: "Only religious or medical coverings are allowed, and your face must be fully visible.", isDont: true),
            GuideTip(symbol: "wand.and.rays", title: "Filters and retouching",
                     detail: "Don't use beauty filters or edit your features. Only crop and background changes are fine.", isDont: true),
        ]),
        GuideSection(title: "Printing", tips: [
            GuideTip(symbol: "printer", title: "Print at 100%",
                     detail: "Turn off “Fit to page” so the photo prints at its true size."),
            GuideTip(symbol: "doc.text.image", title: "Use photo paper",
                     detail: "Matte or glossy photo paper. Plain paper is usually rejected."),
            GuideTip(symbol: "scissors", title: "Cut cleanly",
                     detail: "Cut along the faint guide lines. Don't leave white borders."),
        ]),
    ]
}

/// ✏️ Introduction pages shown on first launch.
struct OnboardingPage: Identifiable {
    let id = UUID()
    let symbol: String
    let title: String
    let message: String
}

enum OnboardingContent {
    static let pages: [OnboardingPage] = [
        OnboardingPage(
            symbol: "person.crop.square.fill",
            title: "Passport photos,\nmade simple",
            message: "Get a photo that meets the official rules for passports, visas and IDs, right from your phone."
        ),
        OnboardingPage(
            symbol: "camera.viewfinder",
            title: "We guide every step",
            message: "An on-screen oval and live hints help you line up. We crop to the exact size and check the rules for you."
        ),
        OnboardingPage(
            symbol: "printer.fill",
            title: "Print, upload or share",
            message: "Print a sheet at home or a photo shop, or save a digital file for online applications."
        ),
        OnboardingPage(
            symbol: "lock.shield.fill",
            title: "Private by design",
            message: "Everything happens on your device. Your photo is never uploaded unless you choose to share it."
        ),
    ]
}
