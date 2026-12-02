import PhotosUI
import SwiftUI

struct HomeView: View {
    @Environment(PhotoSession.self) private var session
    @Environment(Router.self) private var router

    @State private var showSpecPicker = false
    @State private var showGuide = false
    @State private var showSettings = false
    @State private var pickerItem: PhotosPickerItem?
    @State private var toast: ToastMessage?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DS.Spacing.lg) {
                header
                TipCard(tip: Tips.welcome)

                VStack(alignment: .leading, spacing: DS.Spacing.sm) {
                    StepLabel(number: 1, title: "Choose your document")
                    SpecSummaryCard(spec: session.spec) { showSpecPicker = true }
                }

                VStack(alignment: .leading, spacing: DS.Spacing.sm) {
                    StepLabel(number: 2, title: "Take or choose a photo")
                    actions
                }

                if session.hasPhoto { resumeCard }
                checklist
                guideCard
                disclaimer
            }
            .padding(.horizontal, DS.Spacing.md)
            .padding(.bottom, DS.Spacing.xl)
            .animation(DS.Motion.standard, value: session.hasPhoto)
        }
        .background(DS.Palette.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .toast($toast)
        .sheet(isPresented: $showSpecPicker) {
            SpecPickerView(selectedID: session.spec.id) { session.changeSpec($0) }
        }
        .sheet(isPresented: $showGuide) {
            NavigationStack { PhotoGuideView(spec: session.spec) }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            Task {
                defer { pickerItem = nil }
                if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                    router.path = [.editor]
                    await session.load(image)
                } else {
                    toast = ToastMessage(text: "Couldn't open that photo. Try another one.",
                                         symbol: "exclamationmark.triangle.fill", isError: true)
                }
            }
        }
    }

    // MARK: Sections

    private var header: some View {
        VStack(alignment: .leading, spacing: DS.Spacing.xs) {
            HStack {
                Text(AppConfig.appName)
                    .overline()
                    .foregroundStyle(DS.Palette.accent)
                Spacer()
                Button { showSettings = true } label: {
                    Image(systemName: "gearshape")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(DS.Palette.textSecondary)
                        .frame(width: DS.Size.minTapTarget, height: DS.Size.minTapTarget)
                }
                .accessibilityLabel("Settings")
            }
            Text("ID photos that pass, first time.")
                .font(DS.Typography.display)
                .foregroundStyle(DS.Palette.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            Text("We size, crop and check your photo against the official rules, then you print or share it.")
                .font(DS.Typography.callout)
                .foregroundStyle(DS.Palette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, DS.Spacing.xs)
    }

    private var actions: some View {
        VStack(spacing: DS.Spacing.sm) {
            Button("Take photo", systemImage: "camera.fill") { router.openCamera() }
                .buttonStyle(.dsPrimary)
                .accessibilityHint("Opens the camera with an on-screen guide")
            PhotosPicker(selection: $pickerItem, matching: .images, photoLibrary: .shared()) {
                Label("Choose from library", systemImage: "photo.on.rectangle")
            }
            .buttonStyle(.dsSecondary)
            .accessibilityHint("Use a photo you already have")
        }
    }

    private var resumeCard: some View {
        Button { router.path = [.editor] } label: {
            HStack(spacing: DS.Spacing.sm) {
                if let image = session.displayImage {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 48, height: 48)
                        .clipShape(RoundedRectangle(cornerRadius: DS.Radius.sm, style: .continuous))
                        .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Continue editing")
                        .font(DS.Typography.headline)
                        .foregroundStyle(DS.Palette.textPrimary)
                    Text("Pick up where you left off")
                        .font(DS.Typography.subheadline)
                        .foregroundStyle(DS.Palette.textSecondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(DS.Palette.textTertiary)
            }
            .dsCard(padding: DS.Spacing.sm)
        }
        .buttonStyle(PressableStyle())
    }

    private var checklist: some View {
        VStack(alignment: .leading, spacing: DS.Spacing.sm) {
            SectionHeader("Before you start", subtitle: "Five things that get photos accepted")
            VStack(alignment: .leading, spacing: DS.Spacing.sm) {
                ForEach(Tips.preShootChecklist) { item in
                    HStack(spacing: DS.Spacing.sm) {
                        Image(systemName: item.symbol)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(DS.Palette.accent)
                            .frame(width: 28)
                            .accessibilityHidden(true)
                        Text(item.text)
                            .font(DS.Typography.subheadline)
                            .foregroundStyle(DS.Palette.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .dsCard()
        }
    }

    private var guideCard: some View {
        Button { showGuide = true } label: {
            HStack(spacing: DS.Spacing.sm) {
                IconTile(systemName: "lightbulb.max.fill", tint: DS.Palette.warning, background: DS.Palette.warningSoft)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Photo guide")
                        .font(DS.Typography.headline)
                        .foregroundStyle(DS.Palette.textPrimary)
                    Text("Rules for \(session.spec.countryName), plus lighting and pose tips")
                        .font(DS.Typography.subheadline)
                        .foregroundStyle(DS.Palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(DS.Palette.textTertiary)
            }
            .dsCard()
        }
        .buttonStyle(PressableStyle())
    }

    private var disclaimer: some View {
        Label("Rules change. Always confirm the current requirements with the issuing authority before you submit.",
              systemImage: "info.circle")
            .font(DS.Typography.caption)
            .foregroundStyle(DS.Palette.textTertiary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - Pieces

/// Numbered label that makes the order of tasks obvious.
struct StepLabel: View {
    let number: Int
    let title: String

    var body: some View {
        HStack(spacing: DS.Spacing.xs) {
            Text("\(number)")
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(DS.Palette.onAccent)
                .frame(width: 22, height: 22)
                .background(DS.Palette.accentFill, in: Circle())
            Text(title)
                .font(DS.Typography.headline)
                .foregroundStyle(DS.Palette.textPrimary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Step \(number): \(title)")
        .accessibilityAddTraits(.isHeader)
    }
}

struct SpecSummaryCard: View {
    let spec: PhotoSpec
    let onChange: () -> Void

    var body: some View {
        Button(action: onChange) {
            VStack(alignment: .leading, spacing: DS.Spacing.md) {
                HStack(spacing: DS.Spacing.sm) {
                    FlagTile(flag: spec.flag, size: 56)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(spec.countryName)
                            .font(DS.Typography.headline)
                            .foregroundStyle(DS.Palette.textPrimary)
                        Text(spec.document.title)
                            .font(DS.Typography.subheadline)
                            .foregroundStyle(DS.Palette.textSecondary)
                    }
                    Spacer(minLength: DS.Spacing.xs)
                    Text("Change")
                        .font(DS.Typography.subheadline.weight(.semibold))
                        .foregroundStyle(DS.Palette.accent)
                        .padding(.horizontal, DS.Spacing.sm)
                        .frame(minHeight: 36)
                        .background(DS.Palette.accentSoft, in: RoundedRectangle(cornerRadius: DS.Radius.sm, style: .continuous))
                }
                FlowLayout {
                    InfoChip(systemName: "ruler", text: spec.fullSizeLabel)
                    InfoChip(systemName: "person.crop.square", text: spec.headLabel)
                    InfoChip(systemName: "paintpalette", text: spec.backgroundLabel)
                }
            }
            .dsCard()
        }
        .buttonStyle(PressableStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(spec.countryName) \(spec.document.title), \(spec.fullSizeLabel)")
        .accessibilityHint("Double tap to choose a different country or document")
    }
}

#Preview {
    NavigationStack { HomeView() }
        .environment(PhotoSession())
        .environment(Router())
        .environment(TipStore())
}
