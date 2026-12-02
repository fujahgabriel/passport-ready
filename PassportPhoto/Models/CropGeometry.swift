import CoreGraphics

/// How the source image maps into the finished photo.
/// Resolution-independent: rendering at any DPI uses the same crop.
struct CropState: Equatable {
    /// Millimetres of finished photo per source pixel (i.e. zoom).
    var mmPerPixel: CGFloat
    /// Source-image point (pixels, top-left origin) that sits at the photo's centre.
    var center: CGPoint
}

/// Face landmarks measured in the finished photo, in millimetres from the top-left.
struct HeadMeasurement: Equatable {
    let crownY: Double
    let chinY: Double
    let eyeY: Double
    let eyeX: Double
    let photoSize: CGSize

    var headHeight: Double { chinY - crownY }
    var eyeFromBottom: Double { photoSize.height - eyeY }
    var horizontalOffset: Double { eyeX - photoSize.width / 2 }
    var headFullyVisible: Bool { crownY >= 0.5 && chinY <= photoSize.height - 0.5 }
}

/// Output pixel grid for a spec at a given resolution.
struct PhotoGeometry {
    let spec: PhotoSpec
    let pxPerMM: CGFloat
    let outputSize: CGSize

    var dpi: CGFloat { pxPerMM * 25.4 }

    init(spec: PhotoSpec, dpi: CGFloat = 300) {
        self.spec = spec
        pxPerMM = dpi / 25.4
        outputSize = CGSize(width: (spec.widthMM * pxPerMM).rounded(), height: (spec.heightMM * pxPerMM).rounded())
    }

    init(spec: PhotoSpec, pixelSize: PixelSize) {
        self.spec = spec
        pxPerMM = CGFloat(pixelSize.width) / spec.widthMM
        outputSize = CGSize(width: pixelSize.width, height: pixelSize.height)
    }
}

enum CropMath {
    static let zoomRange: ClosedRange<CGFloat> = 0.2...5

    /// Scales and positions so the head matches the spec's target size and eye line.
    static func autoFit(face: FaceMetrics, spec: PhotoSpec) -> CropState {
        let target = spec.headTarget
        let mmPerPixel = target.height / max(face.headHeight, 1)
        let center = CGPoint(
            x: face.eyeCenter.x - (target.centerX - spec.widthMM / 2) / mmPerPixel,
            y: face.eyeCenter.y - (target.eyeY - spec.heightMM / 2) / mmPerPixel
        )
        return CropState(mmPerPixel: mmPerPixel, center: center)
    }

    /// Fallback when no face is found: cover the frame with the image, centred.
    static func fill(imageSize: CGSize, spec: PhotoSpec) -> CropState {
        let scale = max(spec.widthMM / max(imageSize.width, 1), spec.heightMM / max(imageSize.height, 1))
        return CropState(mmPerPixel: scale, center: CGPoint(x: imageSize.width / 2, y: imageSize.height / 2))
    }

    /// Maps a source pixel into finished-photo millimetres.
    static func photoPoint(_ p: CGPoint, crop: CropState, spec: PhotoSpec) -> CGPoint {
        CGPoint(
            x: spec.widthMM / 2 + (p.x - crop.center.x) * crop.mmPerPixel,
            y: spec.heightMM / 2 + (p.y - crop.center.y) * crop.mmPerPixel
        )
    }

    static func measure(face: FaceMetrics, crop: CropState, spec: PhotoSpec) -> HeadMeasurement {
        let eye = photoPoint(face.eyeCenter, crop: crop, spec: spec)
        let crown = spec.heightMM / 2 + (face.crownY - crop.center.y) * crop.mmPerPixel
        let chin = spec.heightMM / 2 + (face.chinY - crop.center.y) * crop.mmPerPixel
        return HeadMeasurement(crownY: crown, chinY: chin, eyeY: eye.y, eyeX: eye.x, photoSize: spec.sizeMM)
    }

    /// The part of the source image that ends up in the photo.
    static func visibleSourceRect(crop: CropState, spec: PhotoSpec) -> CGRect {
        let w = spec.widthMM / crop.mmPerPixel
        let h = spec.heightMM / crop.mmPerPixel
        return CGRect(x: crop.center.x - w / 2, y: crop.center.y - h / 2, width: w, height: h)
    }

    static func coversFrame(crop: CropState, spec: PhotoSpec, imageSize: CGSize) -> Bool {
        CGRect(origin: .zero, size: imageSize).insetBy(dx: -1, dy: -1)
            .contains(visibleSourceRect(crop: crop, spec: spec))
    }
}
