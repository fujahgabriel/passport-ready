import SwiftUI

struct ExportView: View {
    enum Mode: String, CaseIterable, Identifiable {
        case print = "Print"
        case digital = "Digital"
        var id: String { rawValue }

        var symbol: String { self == .print ? "printer.fill" : "iphone.and.arrow.forward" }

        var subtitle: String {
            switch self {
            case .print: "Sheet of photos to print at home or a photo shop"
            case .digital: "One file for online applications"
            }
        }
    }

    @Environment(PhotoSession.self) private var session
    @Environment(Router.self) private var router

    @State private var mode: Mode = .print
    @State private var paper: PaperSize = AppConfig.paperSizes.first ?? .fourBySix
    @State private var photo: UIImage?
    @State private var sheetPreview: UIImage?
    @State private var shareItems: ShareItems?
    @State private var toast: ToastMessage?
    @State private var isWorking = false

    private static let printDPI: CGFloat = AppConfig.printDPI
    private static let digitalDPI: CGFloat = AppConfig.digitalDPI

    private var layout: SheetLayout { SheetLayout.make(paper: paper, photoSize: session.spec.sizeMM) }

    private var digitalGeometry: PhotoGeometry {
        if let digital = session.spec.digital {
            return PhotoGeometry(spec: session.spec, pixelSize: digital.pixelSize)
        }
        return PhotoGeometry(spec: session.spec, dpi: Self.digitalDPI)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: DS.Spacing.lg) {
                FlowSteps(current: 2)

                VStack(alignment: .leading, spacing: DS.Spacing.sm) {
                    Text("How will you use it?")
                        .font(DS.Typography.headline)
                        .foregroundStyle(DS.Palette.textPrimary)
                    HStack(spacing: DS.Spacing.sm) {
                        ForEach(Mode.allCases) { option in
                            ModeCard(mode: option, isSelected: mode == option) { mode = option }
                        }
                    }
                }

                TipCard(tip: mode == .print ? Tips.exportWhere : Tips.exportDigital)
                preview
                details
                actions
                if mode == .print { printTip }
            }
            .padding(DS.Spacing.md)
            .animation(DS.Motion.standard, value: mode)
        }
        .background(DS.Palette.background.ignoresSafeArea())
        .navigationTitle("Save & print")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Done") {
                    router.popToRoot()
                }
            }
        }
        .toast($toast)
        .sheet(item: $shareItems) { items in
            ActivityView(items: items.urls)
                .presentationDetents([.medium, .large])
                .ignoresSafeArea()
        }
        .task { renderPreviews() }
        .onChange(of: paper) { renderSheetPreview() }
        .overlay {
            if isWorking {
                ProgressView()
                    .controlSize(.large)
                    .padding(DS.Spacing.lg)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: DS.Radius.md))
            }
        }
    }

    // MARK: Preview

    @ViewBuilder
    private var preview: some View {
        ZStack {
            switch mode {
            case .print:
                if let sheetPreview {
                    Image(uiImage: sheetPreview)
                        .resizable()
                        .scaledToFit()
                        .background(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                        .shadow(color: .black.opacity(0.14), radius: 14, y: 6)
                        .frame(maxHeight: 340)
                        .accessibilityLabel("Print sheet with \(layout.count) photos on \(paper.name) paper")
                }
            case .digital:
                if let photo {
                    Image(uiImage: photo)
                        .resizable()
                        .scaledToFit()
                        .shadow(color: .black.opacity(0.14), radius: 14, y: 6)
                        .frame(maxHeight: 280)
                        .accessibilityLabel("Finished photo")
                }
            }
            if photo == nil { ProgressView() }
        }
        .frame(maxWidth: .infinity, minHeight: 300)
        .padding(DS.Spacing.lg)
        .background(DS.Palette.surfaceSunken, in: RoundedRectangle(cornerRadius: DS.Radius.lg, style: .continuous))
    }

    // MARK: Details

    private var details: some View {
        VStack(spacing: 0) {
            DetailRow(title: "Document", value: "\(session.spec.flag) \(session.spec.title)")
            Divider()
            DetailRow(title: "Photo size", value: session.spec.fullSizeLabel)
            Divider()
            switch mode {
            case .print:
                HStack {
                    Text("Paper").foregroundStyle(DS.Palette.textSecondary)
                    Spacer()
                    Picker("Paper", selection: $paper) {
                        ForEach(AppConfig.paperSizes) { Text($0.name).tag($0) }
                    }
                    .pickerStyle(.menu)
                    .tint(DS.Palette.accent)
                }
                .font(DS.Typography.subheadline)
                .padding(.vertical, DS.Spacing.xs)
                Divider()
                DetailRow(title: "Photos per sheet", value: "\(layout.count)")
                Divider()
                DetailRow(title: "Resolution", value: "\(Int(Self.printDPI)) dpi")
            case .digital:
                let size = digitalGeometry.outputSize
                DetailRow(title: "Pixels", value: "\(Int(size.width)) × \(Int(size.height)) px")
                Divider()
                DetailRow(title: "Format", value: session.spec.digital?.maxFileKB.map { "JPEG · under \($0) KB" } ?? "JPEG")
            }
        }
        .dsCard(padding: DS.Spacing.md)
    }

    // MARK: Actions

    private var actions: some View {
        VStack(spacing: DS.Spacing.sm) {
            Button("Share", systemImage: "square.and.arrow.up") { run(share) }
                .buttonStyle(.dsPrimary)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: DS.Spacing.sm), GridItem(.flexible(), spacing: DS.Spacing.sm)],
                      spacing: DS.Spacing.sm) {
                ActionTile(systemName: "photo.badge.plus", title: "Save to Photos") { run(saveToPhotos) }
                if mode == .print {
                    ActionTile(systemName: "printer", title: "Print") { printSheet() }
                    ActionTile(systemName: "doc.richtext", title: "Export PDF") { run(exportPDF) }
                } else {
                    ActionTile(systemName: "folder", title: "Save to Files") { run(share) }
                }
            }
        }
        .disabled(photo == nil || isWorking)
    }

    private var printTip: some View {
        HStack(alignment: .top, spacing: DS.Spacing.sm) {
            IconTile(systemName: "ruler", size: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text("Print at actual size")
                    .font(DS.Typography.subheadline.weight(.semibold))
                    .foregroundStyle(DS.Palette.textPrimary)
                Text("Turn off “Fit to page” and print at 100% on \(paper.name) photo paper. Cut along the faint guides.")
                    .font(DS.Typography.subheadline)
                    .foregroundStyle(DS.Palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .dsCard()
    }

    // MARK: Work

    private func renderPreviews() {
        photo = session.renderPhoto(PhotoGeometry(spec: session.spec, dpi: Self.printDPI))
        renderSheetPreview()
    }

    private func renderSheetPreview() {
        guard let photo else { return }
        sheetPreview = SheetRenderer.image(layout: layout, photo: photo, footer: session.sheetFooter, dpi: 110)
    }

    private func run(_ work: @escaping () async throws -> Void) {
        isWorking = true
        Task {
            do { try await work() } catch {
                toast = ToastMessage(text: error.localizedDescription, symbol: "exclamationmark.triangle.fill", isError: true)
            }
            isWorking = false
        }
    }

    /// The JPEG for the current mode.
    private func makeJPEG() throws -> URL {
        switch mode {
        case .digital:
            let geometry = digitalGeometry
            guard let image = session.renderPhoto(geometry) else { throw ExportError.encodingFailed }
            let data = try ExportService.jpegData(image, dpi: geometry.dpi, maxKB: session.spec.digital?.maxFileKB)
            return try ExportService.write(data, fileName: "\(session.fileBaseName)-digital.jpg")
        case .print:
            guard let photo else { throw ExportError.encodingFailed }
            let sheet = SheetRenderer.image(layout: layout, photo: photo, footer: session.sheetFooter, dpi: Self.printDPI)
            let data = try ExportService.jpegData(sheet, dpi: Self.printDPI)
            return try ExportService.write(data, fileName: "\(session.fileBaseName)-\(paper.id)-sheet.jpg")
        }
    }

    private func share() async throws {
        shareItems = ShareItems(urls: [try makeJPEG()])
    }

    private func saveToPhotos() async throws {
        try await ExportService.saveToPhotos(fileURL: try makeJPEG())
        toast = ToastMessage(text: "Saved to Photos")
    }

    private func exportPDF() async throws {
        guard let photo else { throw ExportError.encodingFailed }
        let data = SheetRenderer.pdf(layout: layout, photo: photo, footer: session.sheetFooter, title: session.spec.title)
        let url = try ExportService.write(data, fileName: "\(session.fileBaseName)-\(paper.id)-sheet.pdf")
        shareItems = ShareItems(urls: [url])
    }

    private func printSheet() {
        guard let photo else { return }
        PrintService.shared.print(layout: layout, photo: photo, footer: session.sheetFooter,
                                  jobName: session.spec.title) { result in
            switch result {
            case .success(true): toast = ToastMessage(text: "Sent to printer", symbol: "printer.fill")
            case .success(false): break
            case .failure(let error):
                toast = ToastMessage(text: error.localizedDescription, symbol: "exclamationmark.triangle.fill", isError: true)
            }
        }
    }
}

/// Large, explained choice instead of a terse segmented control.
private struct ModeCard: View {
    let mode: ExportView.Mode
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: DS.Spacing.xs) {
                HStack {
                    Image(systemName: mode.symbol)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(isSelected ? DS.Palette.accent : DS.Palette.textSecondary)
                    Spacer()
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(isSelected ? DS.Palette.accent : DS.Palette.border)
                }
                Text(mode.rawValue)
                    .font(DS.Typography.headline)
                    .foregroundStyle(DS.Palette.textPrimary)
                Text(mode.subtitle)
                    .font(DS.Typography.caption)
                    .foregroundStyle(DS.Palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.leading)
            }
            .padding(DS.Spacing.sm)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(isSelected ? DS.Palette.accentSoft : DS.Palette.surface,
                        in: RoundedRectangle(cornerRadius: DS.Radius.md, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: DS.Radius.md, style: .continuous)
                    .strokeBorder(isSelected ? DS.Palette.accent : DS.Palette.border, lineWidth: isSelected ? 2 : 1)
            )
        }
        .buttonStyle(PressableStyle())
        .sensoryFeedback(.selection, trigger: isSelected)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

private struct DetailRow: View {
    let title: String
    let value: String

    var body: some View {
        HStack {
            Text(title).foregroundStyle(DS.Palette.textSecondary)
            Spacer()
            Text(value)
                .foregroundStyle(DS.Palette.textPrimary)
                .multilineTextAlignment(.trailing)
        }
        .font(DS.Typography.subheadline)
        .padding(.vertical, DS.Spacing.sm)
        .accessibilityElement(children: .combine)
    }
}
