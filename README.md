# Passport Ready (iOS)

A free, open-source iPhone app for taking passport, visa and ID photos that meet each country's rules, then printing, saving or sharing them. It's designed so anyone can get an accepted photo first time, without knowing the rules in advance.

[![CI](../../actions/workflows/ci.yml/badge.svg)](../../actions/workflows/ci.yml)
License: [MIT](LICENSE)

## Features

**Easy for anyone**
- A short introduction on first launch, and numbered steps on Home (1 Choose your document, 2 Take or choose a photo).
- A step tracker (Photo → Adjust → Save) so people always know where they are.
- A "Before you start" checklist, plus rotating tips in the camera.
- Dismissible tip cards on each screen. People can turn them off or show them again in Settings.
- A plain-language verdict ("Looks great!" or "2 things to fix"). Every failed check says how to fix it, and a Retake button appears when a new photo is needed.
- Always-visible tools (Auto-fit, Guides, Size, Retake) instead of hidden menus. Large touch targets, Dynamic Type, VoiceOver and dark mode throughout.

**Photo tools**
- **23 built-in specs**: US (passport and visa), Canada, UK, Schengen, Germany, France, Italy, Netherlands, Ireland, Nigeria, Ghana, South Africa, India (passport and visa), China, Japan, South Korea, Singapore, Australia, New Zealand, UAE, plus a generic ICAO 35 × 45 mm. Specs live in an editable JSON file.
- **Guided camera**: a frame at the photo's shape, a head oval, live hints ("Move a little closer"), a self-timer, front/back camera switching and library import.
- **Auto-fit**: face detection places the head at the right size and eye height for the chosen spec. Pinch and drag to fine-tune against guide ovals, with live measurements in millimetres.
- **Background replacement** on the device: white, off-white, light grey or light blue. The recommended colour is applied automatically.
- **Compliance checks**: one person, head size, eye position, centring, full head visible, tilt, facing the camera, exposure, shadows, sharpness, background and frame coverage.
- **Export**
  - *Print*: a sheet on 4×6 in, 10×15 cm, 5×7 in, A4 or Letter paper, with cut guides. Printed at true size, saved as a JPEG or PDF.
  - *Digital*: a single file at the official upload size, compressed under the file-size limit where there is one.
  - Share, Save to Photos, Save to Files.
- **Private**: everything runs on the device. No network, no analytics. See [SECURITY.md](SECURITY.md).

## Getting started

Requirements: Xcode 16 or later, iOS 17 or later (iPhone), and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
brew install xcodegen
make open      # generate the Xcode project and open it
make test      # run the unit tests
make help      # list all commands
```

Then pick an iPhone simulator in Xcode and press **⌘R**. The simulator has no camera, so drag a portrait photo onto it and use **Choose from library**.

**New to Xcode, or running on your own iPhone?** Follow the step-by-step [Setup guide](docs/SETUP.md). It covers installing the tools, signing, running on a device, tests, releases and troubleshooting.

## Make it yours

Fork it and rebrand it in minutes. Most changes need no Swift:

| Change | File |
|---|---|
| App name, bundle id, team | `Configs/Base.xcconfig` |
| Countries and documents | `PassportPhoto/Resources/specs.json` |
| Brand colour | `DS.Brand` in `DesignSystem/Tokens.swift` |
| Tips, guide, introduction | `PassportPhoto/Content/` |
| Features, defaults, paper sizes | `PassportPhoto/Config/AppConfig.swift` |

The full walkthrough is in [docs/CUSTOMIZING.md](docs/CUSTOMIZING.md).

## Project structure

```
Configs/          Build settings for branding & signing (xcconfig)
PassportPhoto/
  App/            App entry, routing, PhotoSession (editing state), TipStore
  Config/         AppConfig: feature flags, defaults, links
  Content/        Tips, checklist, fix-it text, guide and introduction copy
  DesignSystem/   Tokens, components, guidance components (TipCard, FlowSteps)
  Models/         PhotoSpec, SpecCatalog (JSON loader), crop geometry
  Services/       Face analysis, background removal, compliance checks,
                  rendering, print sheets, export, printing, camera
  Features/       Onboarding, Home, SpecPicker, Camera, Editor, Export, Guide, Settings
  Resources/      specs.json, asset catalog
PassportPhotoTests/  Specs and JSON, crop math, sheet layout, compliance, tips, export
docs/             Design system and customisation guides
```

### How it works

1. `PhotoSession.load(_:)` runs face analysis and background removal in parallel, off the main thread.
2. `CropMath.autoFit` turns the face measurements into a resolution-independent crop.
3. The editor changes that crop, and the measurements and checks update live.
4. `PhotoRenderer` renders the crop at any DPI. `SheetLayout` and `SheetRenderer` tile it onto paper at true size.

## Contributing

New countries and corrections are the most useful contribution, and they only need a JSON edit with an official source. See [CONTRIBUTING.md](CONTRIBUTING.md) and the [Code of Conduct](CODE_OF_CONDUCT.md).

## Accuracy

Photo rules change and offices interpret them differently. The values in `specs.json` follow published guidance at the time they were added. The app always tells people to confirm with the issuing authority. The top of the head is estimated from facial landmarks, because hair isn't detected, so the guide ovals let people fine-tune.

## License

[MIT](LICENSE). Use it, change it, ship it.

## Author

Gabriel Ajenifuja — [github.com/fujahgabriel](https://github.com/fujahgabriel)
