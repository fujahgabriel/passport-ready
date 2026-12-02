# Customising Passport Photo

Everything you'd want to change in a fork lives in a few clearly marked places.
Search the code for ✏️ to find them.

| What | Where | Needs Swift? |
|---|---|---|
| App name, bundle id, Apple team, version | `Configs/Base.xcconfig` (or `Configs/Local.xcconfig`) | No |
| Countries and documents | `PassportPhoto/Resources/specs.json` | No |
| Brand colour | `DS.Brand` in `PassportPhoto/DesignSystem/Tokens.swift` and `AccentColor` in the asset catalog | Hex values only |
| App icon | `PassportPhoto/Resources/Assets.xcassets/AppIcon.appiconset` (one 1024×1024 PNG) | No |
| Tips, checklist, fix-it text | `PassportPhoto/Content/Tips.swift` | Strings only |
| Photo guide and introduction pages | `PassportPhoto/Content/GuideContent.swift` | Strings only |
| Features, defaults, paper sizes, links | `PassportPhoto/Config/AppConfig.swift` | Simple values |

After any change, run `make test`. The tests catch broken specs, missing IDs and tips without fix text.

---

## 1. Rebrand

1. Open `Configs/Base.xcconfig` and set `APP_DISPLAY_NAME` and `BUNDLE_ID_PREFIX` (a reverse-DNS prefix you own).
2. To run on a device, create `Configs/Local.xcconfig` (git-ignored) with:
   ```
   DEVELOPMENT_TEAM = ABCDE12345
   ```
3. Change the four hex values in `DS.Brand` (`Tokens.swift`). Keep enough contrast: white text must be readable on `accentLight`, aim for at least 4.5:1.
4. Update `AccentColor` in the asset catalog to match. System controls like toggles use it.
5. Replace `AppIcon-1024.png`. It must be opaque, with no transparency.
6. Point `AppConfig.sourceCodeURL` and `reportIssueURL` at your repository.
7. Run `make project` to regenerate the Xcode project.

## 2. Add or change a country

Edit `PassportPhoto/Resources/specs.json`. Each entry looks like this (example values only; always use the official numbers):

```json
{
  "id": "ke-passport",
  "countryCode": "KE",
  "countryName": "Kenya",
  "region": "africa",
  "document": "passport",
  "widthMM": 35,
  "heightMM": 45,
  "headHeightMM": [32, 36],
  "eyeLineFromBottomMM": [26, 30],
  "backgrounds": ["white", "offWhite"],
  "digital": { "width": 600, "height": 771, "maxFileKB": 500 },
  "inchesLabel": null,
  "notes": ["No glasses.", "Ears visible."]
}
```

| Field | Required | Meaning |
|---|---|---|
| `id` | yes | Unique, lowercase, `country-document` |
| `countryCode` | yes | ISO 3166-1 alpha-2 (shows the flag). Use `""` for international specs |
| `countryName` | yes | Shown in the picker |
| `region` | yes | `international`, `africa`, `americas`, `asiaPacific`, `europe`, `middleEast` |
| `document` | yes | `passport`, `visa`, `idCard`, `residencePermit`, `biometric` |
| `widthMM`, `heightMM` | yes | Printed photo size in millimetres |
| `headHeightMM` | yes | `[min, max]`, measured from the chin to the top of the hair |
| `eyeLineFromBottomMM` | no | `[min, max]` from the bottom edge to the eyes. Only if the authority specifies it |
| `backgrounds` | yes | Accepted colours, **recommended first**: `white`, `offWhite`, `lightGrey`, `lightBlue` |
| `digital` | no | Exact pixel size (and optional file-size cap) for online uploads |
| `inchesLabel` | no | e.g. `"2 × 2 in"` for specs defined in inches |
| `notes` | no | Extra rules shown in the Photo guide |

Then:
- Run `make validate` for a quick JSON syntax check, and `make test` for the full validation.
- In your pull request, link the **official government page** your values come from.

To change which specs appear under "Popular", or which one is selected on first launch, edit `AppConfig.popularSpecIDs` and `AppConfig.defaultSpecID`.

### Adding a new background colour

1. Add a case to `BackgroundOption` in `Models/PhotoSpec.swift` with its `title` and `uiColor`.
2. It's then valid in `specs.json` and appears in the editor.

## 3. Edit tips and guidance

- **Tip cards** (`Tips.swift`): each `AppTip` has an `id`. Changing the id shows the tip again to people who dismissed the old one. Keep tips to one idea and under about 25 words.
- **Before-you-start checklist**: `Tips.preShootChecklist`. It shows on Home and the first time the camera opens.
- **Rotating camera tips**: `Tips.camera`.
- **How-to-fix text**: `Tips.fix(for:)`, keyed by check id. `TipsContentTests` fails if a check has no fix.
- **Photo guide and introduction**: `GuideContent.swift`. Add, remove or reorder sections freely.

Writing style: short sentences, second person, say what to do ("Face a window"), not what's wrong. See [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md#writing).

## 4. Turn features on and off

In `AppConfig.swift`:

| Setting | Effect |
|---|---|
| `enableBackgroundReplacement` | `false` hides the background picker and keeps photos as taken |
| `backgroundOptions` | Which colours the editor offers, and in what order |
| `showOnboarding` | `false` skips the introduction |
| `tipsEnabledByDefault` | Whether tips start on (people can change this in Settings) |
| `paperSizes` | Print sheet papers, in order. The first is the default |
| `printDPI`, `digitalDPI` | Output resolution |

To add a paper size, add a `static let` to `PaperSize` in `Services/Rendering.swift` and list it in `AppConfig.paperSizes`.

## 5. Change the look

All visual values are tokens in `DesignSystem/Tokens.swift`, and all reusable views are in `DesignSystem/Components.swift` and `Guidance.swift`. Change a token once and every screen follows. The rules are in [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md).

## 6. Translate

All UI strings are plain Swift string literals, which SwiftUI treats as localisation keys. To add a language, add a String Catalog (`Localizable.xcstrings`) to the target in Xcode, build once to extract the strings, and translate them. Content in `Content/` and `specs.json` notes are not yet extracted automatically. Contributions welcome.
