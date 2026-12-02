import SwiftUI

struct EditorView: View {
    @Environment(PhotoSession.self) private var session
    @Environment(Router.self) private var router

    @State private var showGuides = true
    @State private var showSpecPicker = false
    @State private var dragStartCenter: CGPoint?
    @State private var zoomStart: CGFloat?
    @State private var canvasWidth: CGFloat = 1

    var body: some View {
        VStack(spacing: 0) {
            FlowSteps(current: 1)
                .padding(.horizontal, DS.Spacing.md)
                .padding(.top, DS.Spacing.xs)

            canvas
                .padding(.horizontal, DS.Spacing.xl)
                .padding(.top, DS.Spacing.sm)
                .padding(.bottom, DS.Spacing.sm)

            tools
                .padding(.horizontal, DS.Spacing.md)
                .padding(.bottom, DS.Spacing.sm)

            ScrollView {
                VStack(spacing: DS.Spacing.lg) {
                    ResultSummary(
                        status: session.isProcessing ? nil : session.overallStatus,
                        checks: session.checks,
                        countryName: session.spec.countryName,
                        onRetake: { router.openCamera() }
                    )
                    TipCard(tip: Tips.editorGestures)
                    if let m = session.measurement { MeasurementStrip(measurement: m, spec: session.spec) }
                    if AppConfig.enableBackgroundReplacement {
                        TipCard(tip: Tips.editorBackground)
                        backgroundPicker
                    }
                    ChecklistCard(checks: session.checks, isLoading: session.isProcessing)
                }
                .padding(DS.Spacing.md)
                .animation(DS.Motion.standard, value: session.isProcessing)
            }
            .background(DS.Palette.background)
        }
        .background(DS.Palette.background.ignoresSafeArea())
        .navigationTitle("Adjust your photo")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) { bottomBar }
        .sheet(isPresented: $showSpecPicker) {
            SpecPickerView(selectedID: session.spec.id) { session.changeSpec($0) }
        }
    }

    // MARK: Canvas

    private var canvas: some View {
        PhotoCanvas(
            image: session.displayImage,
            spec: session.spec,
            crop: session.crop,
            showGuides: showGuides && session.hasPhoto,
            fill: Color(uiColor: session.fillColor)
        )
        .overlay {
            if session.isProcessing || session.isCompositing {
                ProgressPill(text: session.isProcessing ? "Analysing photo…" : "Updating background…")
            } else if !session.hasPhoto {
                ContentUnavailableView("No photo", systemImage: "person.crop.square", description: Text("Take or choose a photo to start."))
            }
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { canvasWidth = $0 }
        .shadow(color: .black.opacity(0.12), radius: 16, y: 6)
        .gesture(dragGesture.simultaneously(with: zoomGesture))
        .frame(maxHeight: 300)
        .accessibilityElement()
        .accessibilityLabel("Photo preview, \(session.spec.sizeLabel)")
        .accessibilityHint("Swipe up or down to zoom")
        .accessibilityAdjustableAction { direction in
            let factor: CGFloat = direction == .increment ? 1.03 : 1 / 1.03
            session.crop.mmPerPixel *= factor
        }
    }

    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 1)
            .onChanged { value in
                guard session.hasPhoto else { return }
                let start = dragStartCenter ?? session.crop.center
                dragStartCenter = start
                let pointsPerSourcePixel = session.crop.mmPerPixel * pointsPerMM
                guard pointsPerSourcePixel > 0 else { return }
                session.crop.center = CGPoint(
                    x: start.x - value.translation.width / pointsPerSourcePixel,
                    y: start.y - value.translation.height / pointsPerSourcePixel
                )
            }
            .onEnded { _ in dragStartCenter = nil }
    }

    private var zoomGesture: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                guard session.hasPhoto else { return }
                let start = zoomStart ?? session.crop.mmPerPixel
                zoomStart = start
                let base = baseScale
                session.crop.mmPerPixel = min(max(start * value.magnification, base * CropMath.zoomRange.lowerBound),
                                              base * CropMath.zoomRange.upperBound)
            }
            .onEnded { _ in zoomStart = nil }
    }

    /// Canvas points per millimetre.
    private var pointsPerMM: CGFloat {
        canvasWidth / session.spec.widthMM
    }

    private var baseScale: CGFloat {
        guard let size = session.sourceImage?.pixelSize else { return session.crop.mmPerPixel }
        return CropMath.fill(imageSize: size, spec: session.spec).mmPerPixel
    }

    // MARK: Tools

    /// Always-visible tools: nothing important is hidden in a menu.
    private var tools: some View {
        HStack(spacing: DS.Spacing.xs) {
            ToolButton(symbol: "wand.and.stars", title: "Auto-fit") {
                withAnimation(DS.Motion.standard) { session.autoFit() }
            }
            .disabled(!session.hasPhoto || session.isProcessing)
            .accessibilityHint("Resize and centre your head automatically")

            ToolButton(symbol: showGuides ? "eye" : "eye.slash", title: showGuides ? "Guides on" : "Guides off") {
                showGuides.toggle()
            }
            .disabled(!session.hasPhoto)
            .accessibilityHint("Show or hide the alignment ovals")

            ToolButton(symbol: "ruler", title: "Size") { showSpecPicker = true }
                .accessibilityHint("Change country or document")

            ToolButton(symbol: "camera", title: "Retake") { router.openCamera() }
                .accessibilityHint("Take a new photo")
        }
    }

    // MARK: Background

    private var backgroundPicker: some View {
        VStack(alignment: .leading, spacing: DS.Spacing.sm) {
            SectionHeader("Background", subtitle: backgroundSubtitle)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: DS.Spacing.md) {
                    ForEach(AppConfig.backgroundOptions) { option in
                        Swatch(
                            option: option,
                            isSelected: session.background == option,
                            isRecommended: option == session.spec.recommendedBackground,
                            thumbnail: option == .original ? session.sourceImage : nil
                        ) {
                            Task { await session.setBackground(option) }
                        }
                        .disabled(!session.canReplaceBackground && option != .original)
                    }
                }
                .padding(.vertical, 2)
            }
        }
        .dsCard()
    }

    private var backgroundSubtitle: String {
        if session.isProcessing { return "Finding you in the photo…" }
        if !session.canReplaceBackground && session.hasPhoto {
            return "We couldn't separate you from the background in this photo. Try a retake against a plain wall."
        }
        return "★ = recommended. Accepted: \(session.spec.backgroundLabel)"
    }

    // MARK: Chrome

    private var bottomBar: some View {
        VStack(spacing: DS.Spacing.xs) {
            if let status = session.overallStatus, status != .pass, !session.isProcessing {
                Text(status == .fail ? "Some checks failed. You can still continue." : "Review the highlighted checks.")
                    .font(DS.Typography.caption)
                    .foregroundStyle(status.color)
            }
            Button(session.overallStatus == .pass ? "Looks good, continue" : "Continue", systemImage: "arrow.right") {
                router.push(.export)
            }
            .buttonStyle(.dsPrimary)
            .disabled(!session.hasPhoto || session.isProcessing)
        }
        .padding(.horizontal, DS.Spacing.md)
        .padding(.top, DS.Spacing.sm)
        .padding(.bottom, DS.Spacing.xs)
        .background(.bar)
    }
}

// MARK: - Result summary

/// One plain-language verdict at the top, so nobody has to read every check.
private struct ResultSummary: View {
    /// `nil` while still checking.
    let status: CheckStatus?
    let checks: [ComplianceCheck]
    let countryName: String
    let onRetake: () -> Void

    private var issues: [ComplianceCheck] { checks.filter { $0.status != .pass } }
    private var needsRetake: Bool { issues.contains { $0.status == .fail && $0.remedy == .retake } }

    var body: some View {
        HStack(alignment: .top, spacing: DS.Spacing.sm) {
            Group {
                if status == nil {
                    ProgressView()
                } else {
                    Image(systemName: icon)
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(tint)
                }
            }
            .frame(width: 32, height: 32)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(DS.Typography.headline)
                    .foregroundStyle(DS.Palette.textPrimary)
                Text(message)
                    .font(DS.Typography.subheadline)
                    .foregroundStyle(DS.Palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                if needsRetake {
                    Button("Retake photo", systemImage: "camera", action: onRetake)
                        .buttonStyle(DSButtonStyle(kind: .secondary, fullWidth: false, compact: true))
                        .padding(.top, DS.Spacing.xxs)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(DS.Spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(background, in: RoundedRectangle(cornerRadius: DS.Radius.lg, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private var icon: String {
        switch status {
        case .pass: "checkmark.seal.fill"
        case .warning: "exclamationmark.circle.fill"
        default: "xmark.circle.fill"
        }
    }

    private var tint: Color { status?.color ?? DS.Palette.accent }
    private var background: Color { status?.softColor ?? DS.Palette.surfaceSunken }

    private var title: String {
        switch status {
        case nil: "Checking your photo…"
        case .pass?: "Looks great!"
        case .warning?: issues.count == 1 ? "Almost there: 1 thing to review" : "Almost there: \(issues.count) things to review"
        case .fail?: issues.count == 1 ? "1 thing to fix" : "\(issues.count) things to fix"
        }
    }

    private var message: String {
        switch status {
        case nil: "Comparing it with the \(countryName) rules. This takes a few seconds."
        case .pass?: "Your photo passes every check we can run. Tap Continue to print or save it."
        case .warning?: "See the tips under each item below. Most take a second to fix."
        case .fail?: needsRetake
            ? "Some issues need a new photo. Follow the tips below, then retake."
            : "You can fix these here. Tap Auto-fit or follow the tips below."
        }
    }
}

private struct ToolButton: View {
    let symbol: String
    let title: String
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: symbol)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(DS.Palette.accent)
                Text(title)
                    .font(DS.Typography.caption)
                    .foregroundStyle(DS.Palette.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(DS.Palette.surface, in: RoundedRectangle(cornerRadius: DS.Radius.md, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: DS.Radius.md, style: .continuous)
                    .strokeBorder(DS.Palette.border, lineWidth: 1)
            )
            .opacity(isEnabled ? 1 : 0.45)
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(title)
    }
}


// MARK: - Canvas

struct PhotoCanvas: View {
    let image: UIImage?
    let spec: PhotoSpec
    let crop: CropState
    let showGuides: Bool
    let fill: Color

    var body: some View {
        GeometryReader { geo in
            let k = geo.size.width / spec.widthMM
            let scale = crop.mmPerPixel * k
            ZStack(alignment: .topLeading) {
                fill
                if let image {
                    let size = image.pixelSize
                    Image(uiImage: image)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: size.width * scale, height: size.height * scale)
                        .position(
                            x: geo.size.width / 2 + (size.width / 2 - crop.center.x) * scale,
                            y: geo.size.height / 2 + (size.height / 2 - crop.center.y) * scale
                        )
                }
                if showGuides {
                    GuideOverlay(spec: spec, pointsPerMM: k)
                        .transition(.opacity)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
            .animation(DS.Motion.quick, value: showGuides)
        }
        .aspectRatio(spec.aspectRatio, contentMode: .fit)
    }
}

/// Head oval, centre line and (where specified) the permitted eye band.
struct GuideOverlay: View {
    let spec: PhotoSpec
    let pointsPerMM: CGFloat

    var body: some View {
        Canvas { context, size in
            let k = pointsPerMM
            let target = spec.headTarget
            let guide = GraphicsContext.Shading.color(DS.Palette.accent.opacity(0.9))
            let dash = StrokeStyle(lineWidth: 1, dash: [4, 4])

            if let eye = spec.eyeLineFromBottomMM {
                let top = (spec.heightMM - eye.upperBound) * k
                let bottom = (spec.heightMM - eye.lowerBound) * k
                context.fill(Path(CGRect(x: 0, y: top, width: size.width, height: bottom - top)),
                             with: .color(DS.Palette.accent.opacity(0.12)))
            }

            var center = Path()
            center.move(to: CGPoint(x: size.width / 2, y: 0))
            center.addLine(to: CGPoint(x: size.width / 2, y: size.height))
            context.stroke(center, with: .color(DS.Palette.accent.opacity(0.35)), style: dash)

            // Inner and outer ovals mark the allowed head-size range around the target eye line.
            for headHeight in [spec.headHeightMM.lowerBound, spec.headHeightMM.upperBound] {
                let height = headHeight * k
                let width = height * 0.74
                let rect = CGRect(x: target.centerX * k - width / 2,
                                  y: target.eyeY * k - height * PhotoSpec.eyeFractionFromCrown,
                                  width: width, height: height)
                context.stroke(Path(ellipseIn: rect), with: guide, style: dash)
            }

            for y in [target.crownY * k, target.chinY * k] {
                var tick = Path()
                tick.move(to: CGPoint(x: 0, y: y))
                tick.addLine(to: CGPoint(x: 10, y: y))
                tick.move(to: CGPoint(x: size.width - 10, y: y))
                tick.addLine(to: CGPoint(x: size.width, y: y))
                context.stroke(tick, with: guide, lineWidth: 1.5)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - Pieces

private struct ProgressPill: View {
    let text: String

    var body: some View {
        HStack(spacing: DS.Spacing.xs) {
            ProgressView()
            Text(text).font(DS.Typography.subheadline.weight(.medium))
        }
        .padding(.horizontal, DS.Spacing.md)
        .padding(.vertical, DS.Spacing.sm)
        .background(.regularMaterial, in: Capsule())
    }
}

private struct MeasurementStrip: View {
    let measurement: HeadMeasurement
    let spec: PhotoSpec

    var body: some View {
        HStack(spacing: DS.Spacing.sm) {
            MetricTile(title: "Head", value: measurement.headHeight, range: spec.headHeightMM)
            if let eye = spec.eyeLineFromBottomMM {
                MetricTile(title: "Eyes ↑", value: measurement.eyeFromBottom, range: eye)
            }
            MetricTile(title: "Offset", value: abs(measurement.horizontalOffset), range: 0...1.5)
        }
    }
}

private struct MetricTile: View {
    let title: String
    let value: Double
    let range: ClosedRange<Double>

    private var status: CheckStatus {
        if range.contains(value) { return .pass }
        return (range.lowerBound - 1...range.upperBound + 1).contains(value) ? .warning : .fail
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Circle().fill(status.color).frame(width: 6, height: 6)
                Text(title).overline().foregroundStyle(DS.Palette.textTertiary)
            }
            Text("\(PhotoSpec.format(value)) mm")
                .font(DS.Typography.metric)
                .foregroundStyle(DS.Palette.textPrimary)
                .contentTransition(.numericText(value: value))
            Text("\(PhotoSpec.format(range)) mm")
                .font(DS.Typography.caption)
                .foregroundStyle(DS.Palette.textSecondary)
        }
        .dsCard(padding: DS.Spacing.sm)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title): \(PhotoSpec.format(value)) millimetres, \(status.label). Target \(PhotoSpec.format(range)).")
    }
}

private struct Swatch: View {
    let option: BackgroundOption
    let isSelected: Bool
    let isRecommended: Bool
    let thumbnail: UIImage?
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                ZStack {
                    if let thumbnail {
                        Image(uiImage: thumbnail).resizable().scaledToFill()
                    } else if let color = option.uiColor {
                        Color(uiColor: color)
                    }
                }
                .frame(width: 48, height: 48)
                .clipShape(Circle())
                .overlay(Circle().strokeBorder(DS.Palette.border, lineWidth: 1))
                .padding(3)
                .overlay(Circle().strokeBorder(isSelected ? DS.Palette.accent : .clear, lineWidth: 2.5))
                .overlay(alignment: .topTrailing) {
                    if isRecommended {
                        Image(systemName: "star.fill")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 18, height: 18)
                            .background(DS.Palette.accentFill, in: Circle())
                    }
                }

                Text(option.title)
                    .font(DS.Typography.caption)
                    .foregroundStyle(isSelected ? DS.Palette.textPrimary : DS.Palette.textSecondary)
            }
            .opacity(isEnabled ? 1 : 0.4)
        }
        .buttonStyle(PressableStyle())
        .sensoryFeedback(.selection, trigger: isSelected)
        .accessibilityLabel("\(option.title) background\(isRecommended ? ", recommended" : "")")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct ChecklistCard: View {
    let checks: [ComplianceCheck]
    let isLoading: Bool

    private var passed: Int { checks.filter { $0.status == .pass }.count }
    private var worst: CheckStatus { checks.map(\.status).max() ?? .pass }

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Spacing.sm) {
            HStack {
                SectionHeader("Checks", subtitle: isLoading ? "Checking…" : "\(passed) of \(checks.count) passed")
                if !isLoading, !checks.isEmpty {
                    StatusBadge(status: worst, text: worst == .pass ? "Ready" : worst.label)
                }
            }
            if isLoading {
                ForEach(0..<4, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: DS.Radius.sm)
                        .fill(DS.Palette.surfaceSunken)
                        .frame(height: 44)
                }
            } else {
                VStack(spacing: 0) {
                    ForEach(checks.sorted { $0.status > $1.status }) { check in
                        CheckRow(check: check)
                        if check.id != checks.sorted(by: { $0.status > $1.status }).last?.id {
                            Divider().padding(.leading, 36)
                        }
                    }
                }
            }
        }
        .dsCard()
        .animation(DS.Motion.standard, value: checks)
    }
}

private struct CheckRow: View {
    let check: ComplianceCheck

    var body: some View {
        HStack(alignment: .top, spacing: DS.Spacing.sm) {
            Image(systemName: check.status.symbol)
                .font(.system(size: 18))
                .foregroundStyle(check.status.color)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(check.title)
                    .font(DS.Typography.subheadline.weight(.semibold))
                    .foregroundStyle(DS.Palette.textPrimary)
                Text(check.detail)
                    .font(DS.Typography.subheadline)
                    .foregroundStyle(DS.Palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                if let fix = visibleFix {
                    HStack(alignment: .top, spacing: 6) {
                        Image(systemName: "lightbulb.fill")
                            .font(.system(size: 11, weight: .semibold))
                            .padding(.top, 2)
                        Text(fix)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .font(DS.Typography.caption)
                    .foregroundStyle(DS.Palette.accent)
                    .padding(.top, 4)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, DS.Spacing.xs)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(check.title), \(check.status.label). \(check.detail)\(visibleFix.map { ". How to fix: \($0)" } ?? "")")
    }

    /// Only show the fix when something needs attention.
    private var visibleFix: String? {
        check.status == .pass ? nil : check.howToFix
    }
}
