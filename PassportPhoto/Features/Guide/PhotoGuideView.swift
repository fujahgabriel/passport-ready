import SwiftUI

/// How to take a compliant photo, plus the selected document's specific rules.
struct PhotoGuideView: View {
    let spec: PhotoSpec
    /// False when pushed inside another navigation stack (e.g. Settings).
    var showsDoneButton = true

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DS.Spacing.lg) {
                requirements
                ForEach(GuideContent.sections) { section in
                    VStack(alignment: .leading, spacing: DS.Spacing.sm) {
                        SectionHeader(section.title)
                        VStack(spacing: 0) {
                            ForEach(section.tips) { tip in
                                TipRow(tip: tip)
                                if tip.id != section.tips.last?.id { Divider().padding(.leading, 56) }
                            }
                        }
                        .dsCard(padding: DS.Spacing.xs)
                    }
                }
                Label("This guide covers common rules. Always confirm the current requirements with the issuing authority.",
                      systemImage: "info.circle")
                    .font(DS.Typography.caption)
                    .foregroundStyle(DS.Palette.textTertiary)
            }
            .padding(DS.Spacing.md)
        }
        .background(DS.Palette.background.ignoresSafeArea())
        .navigationTitle("Photo guide")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if showsDoneButton {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
    }

    private var requirements: some View {
        VStack(alignment: .leading, spacing: DS.Spacing.md) {
            HStack(spacing: DS.Spacing.sm) {
                FlagTile(flag: spec.flag, size: 48)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Requirements").overline().foregroundStyle(DS.Palette.textTertiary)
                    Text(spec.title).font(DS.Typography.headline).foregroundStyle(DS.Palette.textPrimary)
                }
            }
            VStack(spacing: DS.Spacing.xs) {
                RequirementRow(symbol: "ruler", title: "Photo size", value: spec.fullSizeLabel)
                RequirementRow(symbol: "person.crop.square", title: "Head (chin to crown)", value: "\(PhotoSpec.format(spec.headHeightMM)) mm")
                if let eye = spec.eyeLineFromBottomMM {
                    RequirementRow(symbol: "eye", title: "Eye line from bottom", value: "\(PhotoSpec.format(eye)) mm")
                }
                RequirementRow(symbol: "paintpalette", title: "Background", value: spec.backgroundLabel)
                if let digital = spec.digital {
                    RequirementRow(symbol: "photo", title: "Digital upload",
                                   value: "\(digital.pixelSize.width) × \(digital.pixelSize.height) px")
                }
            }
            if !spec.notes.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(spec.notes, id: \.self) { note in
                        Label(note, systemImage: "checkmark")
                            .font(DS.Typography.subheadline)
                            .foregroundStyle(DS.Palette.textSecondary)
                    }
                }
            }
        }
        .dsCard()
    }
}

private struct RequirementRow: View {
    let symbol: String
    let title: String
    let value: String

    var body: some View {
        HStack {
            Label(title, systemImage: symbol).foregroundStyle(DS.Palette.textSecondary)
            Spacer()
            Text(value).foregroundStyle(DS.Palette.textPrimary).multilineTextAlignment(.trailing)
        }
        .font(DS.Typography.subheadline)
        .accessibilityElement(children: .combine)
    }
}

private struct TipRow: View {
    let tip: GuideTip

    var body: some View {
        HStack(alignment: .top, spacing: DS.Spacing.sm) {
            IconTile(systemName: tip.symbol,
                     tint: tip.isDont ? DS.Palette.danger : DS.Palette.accent,
                     background: tip.isDont ? DS.Palette.dangerSoft : DS.Palette.accentSoft,
                     size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(tip.title)
                    .font(DS.Typography.subheadline.weight(.semibold))
                    .foregroundStyle(DS.Palette.textPrimary)
                Text(tip.detail)
                    .font(DS.Typography.subheadline)
                    .foregroundStyle(DS.Palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(DS.Spacing.xs)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack { PhotoGuideView(spec: SpecCatalog.defaultSpec) }
}
