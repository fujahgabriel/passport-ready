import Foundation

struct ComplianceCheck: Identifiable, Equatable {
    let id: String
    let title: String
    let detail: String
    let status: CheckStatus
}

/// Automated checks against a spec. These catch common problems; they don't
/// replace the issuing authority's own review.
enum ComplianceChecker {
    struct Input {
        var analysis: FaceAnalysis
        var measurement: HeadMeasurement?
        var spec: PhotoSpec
        var background: BackgroundOption
        var coversFrame: Bool
    }

    static func evaluate(_ input: Input) -> [ComplianceCheck] {
        let analysis = input.analysis
        let spec = input.spec
        guard analysis.faceCount > 0, let face = analysis.face else {
            return [ComplianceCheck(id: "face", title: "Face detected",
                                    detail: "No face found. Use a clear, front-facing photo.", status: .fail)]
        }

        var checks: [ComplianceCheck] = []

        checks.append(analysis.faceCount == 1
            ? .init(id: "people", title: "One person", detail: "Only the applicant is in the photo.", status: .pass)
            : .init(id: "people", title: "One person", detail: "\(analysis.faceCount) faces found. Only the applicant should be visible.", status: .fail))

        if let m = input.measurement {
            let r = spec.headHeightMM
            checks.append(.init(
                id: "head", title: "Head size",
                detail: "\(PhotoSpec.format(m.headHeight)) mm (needs \(PhotoSpec.format(r)) mm)",
                status: rangeStatus(m.headHeight, r, tolerance: 1)
            ))

            if let eye = spec.eyeLineFromBottomMM {
                checks.append(.init(
                    id: "eyes", title: "Eye position",
                    detail: "\(PhotoSpec.format(m.eyeFromBottom)) mm from bottom (needs \(PhotoSpec.format(eye)) mm)",
                    status: rangeStatus(m.eyeFromBottom, eye, tolerance: 1)
                ))
            }

            let offset = abs(m.horizontalOffset)
            checks.append(.init(
                id: "center", title: "Centred",
                detail: offset <= 1.5 ? "Face is centred." : "Face is \(PhotoSpec.format(offset)) mm off centre.",
                status: offset <= 1.5 ? .pass : offset <= 3 ? .warning : .fail
            ))

            checks.append(m.headFullyVisible
                ? .init(id: "visible", title: "Full head visible", detail: "Top of head and chin are in frame.", status: .pass)
                : .init(id: "visible", title: "Full head visible", detail: "Top of head or chin is cut off.", status: .fail))
        }

        let roll = abs(face.roll)
        checks.append(.init(
            id: "tilt", title: "Head straight",
            detail: roll <= 5 ? "Head is level." : "Head is tilted \(Int(roll.rounded()))°. Keep it level.",
            status: roll <= 5 ? .pass : roll <= 10 ? .warning : .fail
        ))

        let yaw = abs(face.yaw)
        checks.append(.init(
            id: "facing", title: "Facing camera",
            detail: yaw <= 8 ? "Looking straight ahead." : "Head is turned. Face the camera directly.",
            status: yaw <= 8 ? .pass : yaw <= 15 ? .warning : .fail
        ))

        if let lum = analysis.luminance {
            let status: CheckStatus = (0.28...0.88).contains(lum) ? .pass : .warning
            let detail = lum < 0.28 ? "Face looks too dark. Add soft front light."
                : lum > 0.88 ? "Face looks overexposed. Reduce direct light."
                : "Exposure looks good."
            checks.append(.init(id: "exposure", title: "Exposure", detail: detail, status: status))
        }

        if let balance = analysis.lightingBalance {
            checks.append(.init(
                id: "shadows", title: "Even lighting",
                detail: balance >= 0.75 ? "No strong shadows on the face." : "One side of the face is in shadow. Face a window or light.",
                status: balance >= 0.75 ? .pass : .warning
            ))
        }

        if let quality = face.captureQuality {
            checks.append(.init(
                id: "sharpness", title: "Image quality",
                detail: quality >= 0.3 ? "Sharp and in focus." : "May be blurry. Hold still and use good light.",
                status: quality >= 0.3 ? .pass : .warning
            ))
        }

        switch input.background {
        case .original:
            checks.append(.init(id: "background", title: "Background",
                                detail: "Original background kept. Make sure it's plain and \(spec.backgroundLabel.lowercased()).",
                                status: .warning))
        case let bg where spec.backgrounds.contains(bg):
            checks.append(.init(id: "background", title: "Background", detail: "\(bg.title) is accepted.", status: .pass))
        case let bg:
            checks.append(.init(id: "background", title: "Background",
                                detail: "\(bg.title) may be rejected. Use \(spec.recommendedBackground.title.lowercased()).",
                                status: .warning))
        }

        if !input.coversFrame {
            checks.append(.init(id: "coverage", title: "Fills the frame",
                                detail: "Photo edges are filled with the background colour. Zoom in slightly.",
                                status: .warning))
        }

        return checks
    }

    private static func rangeStatus(_ value: Double, _ range: ClosedRange<Double>, tolerance: Double) -> CheckStatus {
        if range.contains(value) { return .pass }
        if (range.lowerBound - tolerance...range.upperBound + tolerance).contains(value) { return .warning }
        return .fail
    }
}
