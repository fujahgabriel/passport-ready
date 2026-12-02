import CoreImage
import Observation
import SwiftUI
import UIKit

/// The photo being worked on: source image, analysis, crop and background.
/// Shared across Home → Editor → Export.
@MainActor
@Observable
final class PhotoSession {
    private static let specKey = "selectedSpecID"

    var spec: PhotoSpec {
        didSet { UserDefaults.standard.set(spec.id, forKey: Self.specKey) }
    }
    var crop = CropState(mmPerPixel: 0.05, center: .zero)

    private(set) var sourceImage: UIImage?
    /// Source with the chosen background applied.
    private(set) var displayImage: UIImage?
    private(set) var analysis: FaceAnalysis?
    private(set) var background: BackgroundOption = .original
    private(set) var isProcessing = false
    private(set) var isCompositing = false
    private(set) var canReplaceBackground = false

    @ObservationIgnored private var mask: CIImage?
    @ObservationIgnored private var composites: [BackgroundOption: UIImage] = [:]
    @ObservationIgnored private var loadID = UUID()

    init() {
        let saved = UserDefaults.standard.string(forKey: Self.specKey)
        spec = saved.flatMap(SpecCatalog.spec(id:)) ?? SpecCatalog.defaultSpec
    }

    var hasPhoto: Bool { sourceImage != nil }

    var measurement: HeadMeasurement? {
        analysis?.face.map { CropMath.measure(face: $0, crop: crop, spec: spec) }
    }

    var checks: [ComplianceCheck] {
        guard let analysis, let source = sourceImage else { return [] }
        return ComplianceChecker.evaluate(.init(
            analysis: analysis,
            measurement: measurement,
            spec: spec,
            background: background,
            coversFrame: CropMath.coversFrame(crop: crop, spec: spec, imageSize: source.pixelSize)
        ))
    }

    var overallStatus: CheckStatus? { checks.map(\.status).max() }

    /// Colour used behind the photo where the source doesn't reach.
    var fillColor: UIColor { background.uiColor ?? spec.recommendedBackground.uiColor ?? .white }

    // MARK: Loading

    func load(_ image: UIImage) async {
        let id = UUID()
        loadID = id
        isProcessing = true
        analysis = nil
        mask = nil
        canReplaceBackground = false

        let normalized = await Task.detached(priority: .userInitiated) { image.normalized() }.value
        guard id == loadID else { return }
        sourceImage = normalized
        displayImage = normalized
        background = .original
        composites = [.original: normalized]
        crop = CropMath.fill(imageSize: normalized.pixelSize, spec: spec)

        guard let cgImage = normalized.cgImage else {
            analysis = .noFace
            isProcessing = false
            return
        }

        async let analysisTask = Task.detached(priority: .userInitiated) { try? FaceAnalyzer.analyze(cgImage) }.value
        let replaceBackground = AppConfig.enableBackgroundReplacement
        async let maskTask = Task.detached(priority: .userInitiated) {
            replaceBackground ? try? BackgroundRemover.personMask(for: cgImage) : nil
        }.value
        let (result, personMask) = await (analysisTask, maskTask)
        guard id == loadID else { return }

        analysis = result ?? .noFace
        mask = personMask
        canReplaceBackground = personMask != nil && result?.face != nil
        autoFit()
        if canReplaceBackground {
            await setBackground(spec.recommendedBackground)
        }
        isProcessing = false
    }

    func clear() {
        loadID = UUID()
        sourceImage = nil
        displayImage = nil
        analysis = nil
        mask = nil
        composites = [:]
        background = .original
        isProcessing = false
    }

    // MARK: Editing

    func autoFit() {
        guard let source = sourceImage else { return }
        if let face = analysis?.face {
            crop = CropMath.autoFit(face: face, spec: spec)
        } else {
            crop = CropMath.fill(imageSize: source.pixelSize, spec: spec)
        }
    }

    func changeSpec(_ newSpec: PhotoSpec) {
        guard newSpec != spec else { return }
        spec = newSpec
        autoFit()
        if canReplaceBackground, background != .original, !newSpec.backgrounds.contains(background) {
            Task { await setBackground(newSpec.recommendedBackground) }
        }
    }

    func setBackground(_ option: BackgroundOption) async {
        background = option
        if let cached = composites[option] {
            displayImage = cached
            return
        }
        guard let cgImage = sourceImage?.cgImage, let mask, let color = option.uiColor else { return }
        isCompositing = true
        let result = await Task.detached(priority: .userInitiated) {
            BackgroundRemover.composite(cgImage, mask: mask, color: color)
        }.value
        isCompositing = false
        guard let result else { return }
        let image = UIImage(cgImage: result)
        composites[option] = image
        if background == option { displayImage = image }
    }

    // MARK: Output

    func renderPhoto(_ geometry: PhotoGeometry) -> UIImage? {
        guard let displayImage else { return nil }
        return PhotoRenderer.render(source: displayImage, crop: crop, geometry: geometry, fill: fillColor)
    }

    var fileBaseName: String {
        "PassportPhoto-\(spec.id)-\(PhotoSpec.format(spec.widthMM))x\(PhotoSpec.format(spec.heightMM))mm"
    }

    var sheetFooter: String {
        "\(spec.countryName) \(spec.document.title.lowercased()) · \(spec.sizeLabel)"
    }
}
