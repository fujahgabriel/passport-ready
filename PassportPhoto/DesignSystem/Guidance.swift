import SwiftUI

// MARK: - Tip card

/// A dismissible, contextual tip. Hides itself once dismissed or when tips are off.
struct TipCard: View {
    let tip: AppTip

    @Environment(TipStore.self) private var store

    var body: some View {
        if store.shouldShow(tip) {
            HStack(alignment: .top, spacing: DS.Spacing.sm) {
                Image(systemName: tip.symbol)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(DS.Palette.accent)
                    .frame(width: 28, height: 28)
                    // Line up with the title, which sits below the text's top padding.
                    .padding(.top, DS.Spacing.sm - 4)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(tip.title)
                        .font(DS.Typography.subheadline.weight(.semibold))
                        .foregroundStyle(DS.Palette.textPrimary)
                    Text(tip.message)
                        .font(DS.Typography.subheadline)
                        .foregroundStyle(DS.Palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.vertical, DS.Spacing.sm)
                Spacer(minLength: 0)
                Button {
                    withAnimation(DS.Motion.standard) { store.dismiss(tip) }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(DS.Palette.textTertiary)
                        .frame(width: DS.Size.minTapTarget, height: DS.Size.minTapTarget)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Dismiss tip")
            }
            .padding(.leading, DS.Spacing.sm)
            .background(DS.Palette.accentSoft, in: RoundedRectangle(cornerRadius: DS.Radius.lg, style: .continuous))
            .transition(.opacity.combined(with: .scale(scale: 0.97, anchor: .top)))
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Tip: \(tip.title)")
        }
    }
}

// MARK: - Flow steps

/// Shows where the person is in Photo → Adjust → Save.
struct FlowSteps: View {
    static let titles = ["Photo", "Adjust", "Save"]

    /// Zero-based index of the current step.
    let current: Int

    var body: some View {
        HStack(spacing: DS.Spacing.xs) {
            ForEach(Array(Self.titles.enumerated()), id: \.offset) { index, title in
                HStack(spacing: 6) {
                    ZStack {
                        Circle()
                            .fill(index <= current ? DS.Palette.accentFill : DS.Palette.surfaceSunken)
                        if index < current {
                            Image(systemName: "checkmark")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(DS.Palette.onAccent)
                        } else {
                            Text("\(index + 1)")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundStyle(index == current ? DS.Palette.onAccent : DS.Palette.textTertiary)
                        }
                    }
                    .frame(width: 20, height: 20)
                    Text(title)
                        .font(DS.Typography.caption.weight(index == current ? .semibold : .medium))
                        .foregroundStyle(index == current ? DS.Palette.textPrimary : DS.Palette.textTertiary)
                }
                if index < Self.titles.count - 1 {
                    Capsule()
                        .fill(index < current ? DS.Palette.accent : DS.Palette.border)
                        .frame(height: 2)
                        .frame(maxWidth: 40)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Step \(current + 1) of \(Self.titles.count): \(Self.titles[current])")
    }
}

// MARK: - Check remedies

extension ComplianceCheck {
    enum Remedy { case adjust, background, retake, none }

    /// What the person can do about this check.
    var remedy: Remedy {
        switch id {
        case "head", "eyes", "center", "visible", "coverage": .adjust
        case "background": .background
        case "face", "people", "tilt", "facing", "exposure", "shadows", "sharpness": .retake
        default: .none
        }
    }

    var howToFix: String? { Tips.fix(for: id) }
}

#Preview("Guidance") {
    VStack(spacing: DS.Spacing.md) {
        FlowSteps(current: 1)
        TipCard(tip: Tips.editorGestures)
    }
    .padding()
    .background(DS.Palette.background)
    .environment(TipStore())
}
