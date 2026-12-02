# Contributing

Thanks for helping make ID photos easier for everyone. All kinds of contributions are welcome: new countries, corrected rules, translations, bug fixes, design and accessibility improvements.

## Quick start

```sh
brew install xcodegen
make open        # generates PassportPhoto.xcodeproj and opens Xcode
make test        # runs the unit tests
```

The Xcode project is generated from `project.yml` and isn't committed. Don't edit project settings in Xcode; edit `project.yml` or `Configs/Base.xcconfig` instead.

## Adding or correcting a country

This is the most valuable contribution, and you don't need to write Swift.

1. Edit `PassportPhoto/Resources/specs.json` (schema in [docs/CUSTOMIZING.md](docs/CUSTOMIZING.md#2-add-or-change-a-country)).
2. Run `make test`.
3. Open a pull request that links the **official** source (government or embassy site). Values from third-party photo services can't be accepted.

If you can't make the change yourself, open a "Country request" issue with the official link.

## Code guidelines

- **Use the design system.** No raw colours, font sizes or spacing in feature code. Use `DS.Palette`, `DS.Typography`, `DS.Spacing` and the components. See [docs/DESIGN_SYSTEM.md](docs/DESIGN_SYSTEM.md).
- **Keep it easy for everyone.** Every new control needs an accessibility label. Text must scale with Dynamic Type. Touch targets must be at least 44 pt. Don't hide important actions in menus.
- **Plain language.** UI copy follows the [writing rules](docs/DESIGN_SYSTEM.md#writing). Put user-facing tips in `Content/`, not inline.
- **On-device only.** Don't add analytics, network calls or third-party SDKs that send photos or personal data anywhere.
- **Tests.** Add tests for logic in `Models/` and `Services/`. Keep `make test` green.
- Swift 5 language mode, iOS 17 deployment target, SwiftUI first.

## Pull requests

- Keep each PR focused on one change.
- Include screenshots (light and dark) for UI changes.
- Fill in the PR checklist.

## Reporting bugs

Use the bug report template. Include the device, iOS version, the selected document, and steps to reproduce. **Don't attach photos of real people's faces** unless they're you and you're happy for them to be public.

## Code of conduct

This project follows the [Code of Conduct](CODE_OF_CONDUCT.md). Be kind and assume good intent.
