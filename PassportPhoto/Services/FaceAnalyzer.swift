import CoreImage
import CoreImage.CIFilterBuiltins
import UIKit
import Vision

/// Face landmarks in source-image pixels (top-left origin).
struct FaceMetrics: Equatable {
    var faceRect: CGRect
    var eyeCenter: CGPoint
    var chinY: CGFloat
    /// Estimated top of head (Vision doesn't detect hair).
    var crownY: CGFloat
    /// Degrees. 0 = upright.
    var roll: Double
    /// Degrees. 0 = facing the camera.
    var yaw: Double
    var captureQuality: Float?

    var headHeight: CGFloat { chinY - crownY }
}

struct FaceAnalysis: Equatable {
    var faceCount: Int
    var face: FaceMetrics?
    /// Mean luminance of the face region, 0–1.
    var luminance: Double?
    /// Darker half ÷ brighter half of the face, 0–1. Low = strong side shadow.
    var lightingBalance: Double?

    static let noFace = FaceAnalysis(faceCount: 0, face: nil, luminance: nil, lightingBalance: nil)
}

enum FaceAnalyzer {
    private static let context = CIContext(options: [.cacheIntermediates: false])

    /// Runs synchronously; call from a background task.
    static func analyze(_ cgImage: CGImage) throws -> FaceAnalysis {
        let width = CGFloat(cgImage.width)
        let height = CGFloat(cgImage.height)
        let handler = VNImageRequestHandler(cgImage: cgImage, orientation: .up, options: [:])

        let rectangles = VNDetectFaceRectanglesRequest()
        try handler.perform([rectangles])

        // Ignore tiny faces (posters, people far in the background).
        let faces = (rectangles.results ?? []).filter { $0.boundingBox.width * $0.boundingBox.height > 0.008 }
        guard let primary = faces.max(by: { area($0) < area($1) }) else { return .noFace }

        let landmarks = VNDetectFaceLandmarksRequest()
        landmarks.inputFaceObservations = [primary]
        let quality = VNDetectFaceCaptureQualityRequest()
        quality.inputFaceObservations = [primary]
        try? handler.perform([landmarks, quality])

        let observation = landmarks.results?.first ?? primary
        let imageSize = CGSize(width: width, height: height)

        // Vision uses a bottom-left origin; flip to top-left.
        let bbox = VNImageRectForNormalizedRect(primary.boundingBox, Int(width), Int(height))
        let faceRect = CGRect(x: bbox.minX, y: height - bbox.maxY, width: bbox.width, height: bbox.height)
        func flip(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x, y: height - p.y) }
        func points(_ region: VNFaceLandmarkRegion2D?) -> [CGPoint] {
            region?.pointsInImage(imageSize: imageSize).map(flip) ?? []
        }

        let lm = observation.landmarks
        let eyePoints: [CGPoint] = {
            let pupils = points(lm?.leftPupil) + points(lm?.rightPupil)
            if pupils.count >= 2 { return pupils }
            return points(lm?.leftEye) + points(lm?.rightEye)
        }()
        let eyeCenter = eyePoints.isEmpty
            ? CGPoint(x: faceRect.midX, y: faceRect.minY + faceRect.height * 0.38)
            : centroid(eyePoints)

        let contour = points(lm?.faceContour)
        let chinY = contour.map(\.y).max() ?? faceRect.maxY

        let eyeToChin = max(chinY - eyeCenter.y, 1)
        let fraction = PhotoSpec.eyeFractionFromCrown
        let crownY = eyeCenter.y - eyeToChin * fraction / (1 - fraction)

        let metrics = FaceMetrics(
            faceRect: faceRect,
            eyeCenter: eyeCenter,
            chinY: chinY,
            crownY: crownY,
            roll: degrees(primary.roll),
            yaw: degrees(primary.yaw),
            captureQuality: quality.results?.first?.faceCaptureQuality
        )

        let ciImage = CIImage(cgImage: cgImage)
        let left = CGRect(x: bbox.minX, y: bbox.minY, width: bbox.width / 2, height: bbox.height)
        let right = left.offsetBy(dx: bbox.width / 2, dy: 0)
        let lum = averageLuminance(ciImage, in: bbox)
        var balance: Double?
        if let l = averageLuminance(ciImage, in: left), let r = averageLuminance(ciImage, in: right), max(l, r) > 0 {
            balance = min(l, r) / max(l, r)
        }

        return FaceAnalysis(faceCount: faces.count, face: metrics, luminance: lum, lightingBalance: balance)
    }

    private static func area(_ o: VNFaceObservation) -> CGFloat { o.boundingBox.width * o.boundingBox.height }

    private static func degrees(_ radians: NSNumber?) -> Double {
        guard let radians else { return 0 }
        return radians.doubleValue * 180 / .pi
    }

    private static func centroid(_ pts: [CGPoint]) -> CGPoint {
        let sum = pts.reduce(CGPoint.zero) { CGPoint(x: $0.x + $1.x, y: $0.y + $1.y) }
        return CGPoint(x: sum.x / CGFloat(pts.count), y: sum.y / CGFloat(pts.count))
    }

    private static func averageLuminance(_ image: CIImage, in rect: CGRect) -> Double? {
        let filter = CIFilter.areaAverage()
        filter.inputImage = image
        filter.extent = rect
        guard let output = filter.outputImage else { return nil }
        var pixel = [UInt8](repeating: 0, count: 4)
        context.render(output, toBitmap: &pixel, rowBytes: 4,
                       bounds: CGRect(x: 0, y: 0, width: 1, height: 1),
                       format: .RGBA8, colorSpace: CGColorSpaceCreateDeviceRGB())
        return (0.2126 * Double(pixel[0]) + 0.7152 * Double(pixel[1]) + 0.0722 * Double(pixel[2])) / 255
    }
}
