import UIKit

extension UIImage {
    /// Size in pixels.
    var pixelSize: CGSize { CGSize(width: size.width * scale, height: size.height * scale) }

    /// Bakes in EXIF orientation, sets scale to 1 (so points == pixels) and caps size.
    func normalized(maxDimension: CGFloat = 3200) -> UIImage {
        let pixels = pixelSize
        let factor = min(1, maxDimension / max(pixels.width, pixels.height))
        let target = CGSize(width: floor(pixels.width * factor), height: floor(pixels.height * factor))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: target, format: format).image { _ in
            draw(in: CGRect(origin: .zero, size: target))
        }
    }
}
