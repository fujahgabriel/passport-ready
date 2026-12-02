import CoreImage
import CoreImage.CIFilterBuiltins
import UIKit
import Vision

/// Replaces the background behind a person with a flat colour, on-device.
enum BackgroundRemover {
    enum Failure: Error { case noMask }

    private static let context = CIContext(options: [.cacheIntermediates: false])

    /// A soft person mask scaled to the image's size. Runs synchronously.
    static func personMask(for cgImage: CGImage) throws -> CIImage {
        let request = VNGeneratePersonSegmentationRequest()
        request.qualityLevel = .accurate
        request.outputPixelFormat = kCVPixelFormatType_OneComponent8

        let handler = VNImageRequestHandler(cgImage: cgImage, orientation: .up, options: [:])
        try handler.perform([request])
        guard let buffer = request.results?.first?.pixelBuffer else { throw Failure.noMask }

        let mask = CIImage(cvPixelBuffer: buffer)
        let scaleX = CGFloat(cgImage.width) / mask.extent.width
        let scaleY = CGFloat(cgImage.height) / mask.extent.height
        let extent = CGRect(x: 0, y: 0, width: cgImage.width, height: cgImage.height)
        return mask
            .transformed(by: CGAffineTransform(scaleX: scaleX, y: scaleY))
            .clampedToExtent()
            .applyingGaussianBlur(sigma: 1.2)
            .cropped(to: extent)
    }

    static func composite(_ cgImage: CGImage, mask: CIImage, color: UIColor) -> CGImage? {
        let input = CIImage(cgImage: cgImage)
        let background = CIImage(color: CIColor(color: color)).cropped(to: input.extent)
        let blend = CIFilter.blendWithMask()
        blend.inputImage = input
        blend.backgroundImage = background
        blend.maskImage = mask
        guard let output = blend.outputImage else { return nil }
        return context.createCGImage(output, from: input.extent)
    }
}
