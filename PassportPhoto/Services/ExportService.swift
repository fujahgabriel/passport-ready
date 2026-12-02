import ImageIO
import Photos
import UIKit
import UniformTypeIdentifiers

enum ExportError: LocalizedError {
    case encodingFailed
    case photosAccessDenied

    var errorDescription: String? {
        switch self {
        case .encodingFailed: "Couldn't create the image file."
        case .photosAccessDenied: "Allow photo library access in Settings to save photos."
        }
    }
}

enum ExportService {
    /// JPEG with DPI metadata so printers and upload portals read the right physical size.
    /// When `maxKB` is set, quality is reduced step by step until the file fits.
    static func jpegData(_ image: UIImage, dpi: CGFloat, quality: CGFloat = 0.95, maxKB: Int? = nil) throws -> Data {
        guard let cgImage = image.cgImage else { throw ExportError.encodingFailed }

        func encode(_ q: CGFloat) -> Data? {
            let data = NSMutableData()
            guard let destination = CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil) else { return nil }
            let properties: [CFString: Any] = [
                kCGImageDestinationLossyCompressionQuality: q,
                kCGImagePropertyDPIWidth: dpi,
                kCGImagePropertyDPIHeight: dpi,
                kCGImagePropertyJFIFDictionary: [
                    kCGImagePropertyJFIFXDensity: Int(dpi.rounded()),
                    kCGImagePropertyJFIFYDensity: Int(dpi.rounded()),
                    kCGImagePropertyJFIFDensityUnit: 1,
                ],
            ]
            CGImageDestinationAddImage(destination, cgImage, properties as CFDictionary)
            guard CGImageDestinationFinalize(destination) else { return nil }
            return data as Data
        }

        var q = quality
        guard var data = encode(q) else { throw ExportError.encodingFailed }
        if let maxKB {
            while data.count > maxKB * 1024, q > 0.35, let smaller = encode(q - 0.07) {
                q -= 0.07
                data = smaller
            }
        }
        return data
    }

    static func write(_ data: Data, fileName: String) throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("Exports", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent(fileName)
        try data.write(to: url, options: .atomic)
        return url
    }

    /// Saves the file itself (not a re-encoded copy) so DPI metadata survives.
    static func saveToPhotos(fileURL: URL) async throws {
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else { throw ExportError.photosAccessDenied }
        try await PHPhotoLibrary.shared().performChanges {
            PHAssetCreationRequest.forAsset().addResource(with: .photo, fileURL: fileURL, options: nil)
        }
    }
}
