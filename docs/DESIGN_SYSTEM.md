# Passport Photo design system

The rules every screen follows. Code lives in `PassportPhoto/DesignSystem/`:
`Tokens.swift` holds the values (rebrand via `DS.Brand`), `Components.swift` holds the reusable views,
and `Guidance.swift` holds the help components (tips, step tracker).
Feature code uses these only. It never uses raw colours, sizes or fonts.

## Principles

1. **The photo is the hero.** Chrome is quiet: neutral surfaces, one accent colour, no decoration that competes with the image.
2. **Tell people what to do, not what went wrong.** Every check and hint is an instruction ("Move a little closer"), not a code or a score.
3. **One primary action per screen.** It is the filled accent button, usually at the bottom of the screen.
4. **True to size.** Measurements are shown in millimetres, and prints come out at real physical size. No rounding that changes compliance.
5. **Works for everyone.** Dynamic Type, VoiceOver, dark mode and 44 pt touch targets are required.
6. **Never leave people guessing.** Show where they are (`FlowSteps`), what to do next (numbered `StepLabel`s), and how to fix any problem (the fix text on each check). Important actions are visible buttons, never hidden in a menu.
7. **Help in context, then get out of the way.** Tips appear where they're relevant, can be dismissed, and stay dismissed.

## UX patterns for guidance

| Pattern | Component | When |
|---|---|---|
| First-run introduction | `OnboardingView` | Once, on first launch. Skippable; can be replayed from Settings |
| Numbered tasks | `StepLabel` | Home, so the order of tasks is obvious |
| Progress through a flow | `FlowSteps` | Top of Adjust (2/3) and Save (3/3) |
| Contextual tip | `TipCard` | One per topic, near the thing it explains. Dismissible. Text in `Content/Tips.swift` |
| Checklist | Pre-shoot checklist | Home and the first camera visit |
| Ambient tip | Rotating camera tip | One line at a time, every 6 s, never covers the face guide |
| Verdict | `ResultSummary` | Top of Adjust: one sentence, coloured by status, with Retake when a new photo is needed |
| How to fix | Fix line on each check | Shown only for checks that need attention |
| Explained choice | `ModeCard` | When options need a sentence of explanation (Print vs Digital) instead of a terse segmented control |

Tips can be turned off in Settings, and nothing essential lives only in a tip.

## Colour

Semantic tokens in `DS.Palette`. Each one has a light and a dark value.

| Token | Light | Dark | Use |
|---|---|---|---|
| `accent` | `#2F5BEA` | `#7090FF` | Primary buttons, selection, guides, links |
| `accentSoft` | `#EBF0FF` | `#1C2550` | Tertiary buttons, icon tiles, tip cards |
| `accentFill` | `#2F5BEA` | `#3B63F0` | Solid fills behind white text (primary buttons, step badges). ≥ 4.5:1 with white |
| `background` | `#F5F6F8` | `#0A0B0E` | Screen background |
| `surface` | `#FFFFFF` | `#15171C` | Cards, list rows |
| `surfaceSunken` | `#EEF0F3` | `#1D2027` | Chips, preview wells, skeletons |
| `border` | `#E3E6EB` | `#262A33` | 1 pt card and control outlines |
| `textPrimary` | `#0E1116` | `#F2F4F7` | Titles, values |
| `textSecondary` | `#5A6170` | `#A3AAB7` | Body copy, labels |
| `textTertiary` | `#8B92A0` | `#6C7380` | Overlines, footnotes, chevrons |
| `success` / `successSoft` | `#0E9F5E` / `#E3F6EC` | `#34D399` / `#0F2E22` | Passed checks, "ready" camera state |
| `warning` / `warningSoft` | `#D97706` / `#FEF3E2` | `#FBBF24` / `#33260B` | Checks to review |
| `danger` / `dangerSoft` | `#DC2626` / `#FDE8E8` | `#F87171` / `#3A1414` | Failed checks, errors |

Rules:
- Accent is for interaction and guidance only. Never use it for decoration.
- Status colours always come with an icon (`CheckStatus.symbol`) so meaning never depends on colour alone.
- The camera is always dark (`preferredColorScheme(.dark)`) and uses `cameraScrim` and `cameraGuide`.
- Photo background colours (`BackgroundOption`) are content, not UI, so they don't change in dark mode.

## Typography

SF Pro with the rounded design for display text. Every style is a Dynamic Type text style, so it scales.

| Token | Style | Use |
|---|---|---|
| `display` | Large Title, bold, rounded | One per screen, Home hero only |
| `title` | Title 2, bold, rounded | Empty and permission states |
| `sectionTitle` | Title 3, semibold, rounded | `SectionHeader` |
| `headline` | Headline | Card and row titles |
| `body` / `callout` / `subheadline` | System | Copy. `subheadline` inside cards |
| `caption` | Caption, medium | Chips, helper text |
| `overline` | Caption 2, bold, uppercase, 1.2 tracking | Labels above titles (`.overline()`) |
| `metric` | Title 3, semibold, rounded, monospaced digits | Live measurements |
| `button` | Body, semibold, rounded | All buttons |

## Spacing, radius, size

- **Spacing** (4 pt grid): `xxs 4 · xs 8 · sm 12 · md 16 · lg 24 · xl 32 · xxl 48`.
  - Screen side padding is `md`. The gap between sections is `lg`. Card padding is `md`.
- **Radius**: `sm 8` (thumbnails, compact buttons) · `md 14` (buttons, tiles) · `lg 20` (cards) · `xl 28`. Always use `.continuous`.
- **Size**: buttons are 52 pt tall. Icon tiles are 44 pt. The minimum touch target is 44 pt. The shutter is 76 pt.

## Elevation

Flat by default. Cards have a 1 pt `border` and a very soft shadow (`black 3.5%, r10, y3`).
Only the photo itself gets a real shadow (`black 12–14%, r14–16, y6`), so it reads as a physical print.

## Motion

| Token | Curve | Use |
|---|---|---|
| `quick` | snappy, 0.18 s | Press states, toggles |
| `standard` | smooth, 0.32 s | Content swaps, guide colour changes |
| `spring` | response 0.42, damping 0.82 | Toasts and countdown entering or leaving |

Buttons scale to 0.97 on press. Haptics: `impact` on shutter, `success` when the camera framing turns ready, `selection` on swatches.
SwiftUI respects Reduce Motion automatically. Don't add motion that repeats or loops.

## Components

| Component | Use it for | Notes |
|---|---|---|
| `DSButtonStyle` (`.dsPrimary`, `.dsSecondary`, `.dsTertiary`, `.dsTertiaryCompact`) | Every button | One primary per screen. Secondary is outlined. Tertiary is low emphasis |
| `PressableStyle` | Custom tappable cards, tiles, swatches | Gives press feedback without changing colour |
| `.dsCard()` | Grouping related content | Don't nest cards |
| `SectionHeader` | Titles above a card or group | Marked as an accessibility header |
| `IconTile` / `FlagTile` | Leading visual in rows | Decorative; hidden from VoiceOver |
| `InfoChip` | Compact facts (size, head, background) | Use inside `FlowLayout` so chips wrap |
| `StatusBadge` | Overall result of checks | Always icon + text |
| `ActionTile` | Secondary actions in a 2-column grid | Export screen |
| `FlowLayout` | Wrapping chips and tags | |
| `.toast(_:)` | Short confirmations ("Saved to Photos") | Auto-dismisses after 2.4 s. Use `isError` for failures |
| `ActivityView` + `ShareItems` | The system share sheet | |
| `TipCard` | Contextual, dismissible tips | `accentSoft` background, 44 pt dismiss button. Needs `TipStore` in the environment |
| `FlowSteps` | Progress through Photo → Adjust → Save | Reads as "Step 2 of 3: Adjust" to VoiceOver |
| `StepLabel` | Numbered task headings | Marked as a header |
| `ToolButton` | Always-visible editor tools | Icon + label, never icon-only |

## Screen patterns

- **Home**: overline, display title, supporting text, then the spec card, primary and secondary actions, and supporting content.
- **Flow screens** (Adjust, Export): inline nav title, content in a scroll view, primary action pinned in a `.bar` bottom inset.
- **Sheets** (size picker, guide): own `NavigationStack`, inline title, "Done" as the confirmation action.
- **Camera**: full-bleed preview, scrim with a cut-out at the photo's aspect ratio, head oval, one hint capsule, controls on `.ultraThinMaterial`.

## Writing

- Short, direct, second person: "Keep your head level", not "Head roll exceeds tolerance".
- Give the measurement and the target: "33.8 mm (needs 32–36 mm)".
- British/international spelling in UI copy ("centre", "colour") to match an international audience.
- Never promise acceptance. Point people to the issuing authority for the final word.

## Accessibility checklist

- [ ] All text uses `DS.Typography` (Dynamic Type) and wraps with `fixedSize(horizontal: false, vertical: true)` where truncation would hide meaning.
- [ ] Icon-only buttons have an `accessibilityLabel`.
- [ ] Composite rows use `.accessibilityElement(children: .combine)`.
- [ ] Status never relies on colour alone.
- [ ] Contrast: text tokens meet WCAG AA on `surface` and `background` in both appearances.
- [ ] The photo canvas supports `accessibilityAdjustableAction` (swipe up/down to zoom).

## Adding a country or document

Countries live in `PassportPhoto/Resources/specs.json`, so no Swift is needed. The schema and steps are in [CUSTOMIZING.md](CUSTOMIZING.md#2-add-or-change-a-country). `SpecCatalogTests` and `SpecJSONTests` check that every entry is valid and auto-fits correctly.
