import Foundation

/// A short, dismissible hint shown in context.
struct AppTip: Identifiable, Hashable {
    /// Stable id. Changing it shows the tip again to people who dismissed it.
    let id: String
    let symbol: String
    let title: String
    let message: String
}

/// ✏️ All in-app tip copy lives here so it's easy to edit or translate.
/// Keep tips short (one idea, under ~25 words) and phrased as an action.
enum Tips {
    // MARK: Screen tips (dismissible cards)

    static let welcome = AppTip(
        id: "home.welcome", symbol: "hand.wave.fill",
        title: "New here? It takes about a minute",
        message: "Follow the numbered steps below. We'll guide you through the camera and tell you if anything needs fixing."
    )

    static let chooseDocument = AppTip(
        id: "home.document", symbol: "globe",
        title: "Pick the right document first",
        message: "Passports and visas for the same country can need different sizes. Tap Change to find yours."
    )

    static let editorGestures = AppTip(
        id: "editor.gestures", symbol: "hand.draw.fill",
        title: "Fine-tune the fit",
        message: "Pinch to resize and drag to move. Keep the top of your head and chin between the two dashed ovals."
    )

    static let editorBackground = AppTip(
        id: "editor.background", symbol: "paintpalette.fill",
        title: "Clean up the background",
        message: "We replace the background for you. The star marks the colour the rules recommend."
    )

    static let exportWhere = AppTip(
        id: "export.where", symbol: "storefront.fill",
        title: "No printer? No problem",
        message: "Share the print sheet with a pharmacy or photo shop and ask for a 4 × 6 in (10 × 15 cm) print. It's usually very cheap."
    )

    static let exportDigital = AppTip(
        id: "export.digital", symbol: "icloud.and.arrow.up.fill",
        title: "Applying online?",
        message: "Use Digital. It creates a single file at the size and file limit the application form expects."
    )

    // MARK: Before you shoot (camera checklist)

    struct ChecklistItem: Identifiable, Hashable {
        let symbol: String
        let text: String
        var id: String { text }
    }

    static let preShootChecklist: [ChecklistItem] = [
        ChecklistItem(symbol: "rectangle.portrait", text: "Stand in front of a plain, light wall"),
        ChecklistItem(symbol: "sun.max.fill", text: "Face a window or soft light, no harsh shadows"),
        ChecklistItem(symbol: "eyeglasses", text: "Take off glasses, hats and headphones"),
        ChecklistItem(symbol: "face.smiling", text: "Neutral expression, mouth closed, eyes open"),
        ChecklistItem(symbol: "person.2.fill", text: "If you can, ask someone to take it at eye level"),
    ]

    // MARK: Camera (rotating, one at a time)

    static let camera: [String] = [
        "Face a window for soft, even light.",
        "Hold the phone at eye level, not below your chin.",
        "Keep your shoulders square and your head level.",
        "Push hair away from your eyes and face.",
        "Use the timer so the phone stays still.",
        "Back camera gives a sharper photo. Ask a friend to help.",
    ]

    // MARK: How to fix a check

    /// Plain-language fixes keyed by `ComplianceCheck.id`.
    static func fix(for checkID: String) -> String? {
        switch checkID {
        case "face": "Retake the photo facing the camera with your whole face visible and well lit."
        case "people": "Retake with only you in the frame. Crop out anyone else behind you."
        case "head": "Tap Auto-fit, or pinch until your head fills the space between the dashed ovals."
        case "eyes": "Drag the photo up or down so your eyes sit inside the shaded band."
        case "center": "Drag sideways until your nose lines up with the dashed centre line."
        case "visible": "Pinch to zoom out so there's a little space above your hair and below your chin."
        case "tilt": "Retake with your head straight. Imagine a book balanced on top."
        case "facing": "Retake looking straight into the lens, not at the screen."
        case "exposure": "Retake facing a window in daylight, or turn on more soft light."
        case "shadows": "Retake facing the light so both sides of your face are evenly lit."
        case "sharpness": "Retake holding still, or use the timer. Clean the camera lens."
        case "background": "Pick one of the starred background colours below."
        case "coverage": "Zoom in slightly so the photo fills the whole frame."
        default: nil
        }
    }
}
