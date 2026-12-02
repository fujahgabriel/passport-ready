import UIKit

// MARK: - Single photo

enum PhotoRenderer {
    /// Renders the finished photo at the geometry's exact pixel size.
    static func render(source: UIImage, crop: CropState, geometry: PhotoGeometry, fill: UIColor) -> UIImage {
        let size = geometry.outputSize
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let outputPxPerSourcePx = crop.mmPerPixel * geometry.pxPerMM
        let sourcePixels = source.pixelSize
        let drawRect = CGRect(
            x: size.width / 2 - crop.center.x * outputPxPerSourcePx,
            y: size.height / 2 - crop.center.y * outputPxPerSourcePx,
            width: sourcePixels.width * outputPxPerSourcePx,
            height: sourcePixels.height * outputPxPerSourcePx
        )
        return UIGraphicsImageRenderer(size: size, format: format).image { ctx in
            fill.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            ctx.cgContext.interpolationQuality = .high
            source.draw(in: drawRect)
        }
    }
}

// MARK: - Paper & sheet layout

struct PaperSize: Identifiable, Hashable {
    let id: String
    let name: String
    let widthMM: Double
    let heightMM: Double

    static let fourBySix = PaperSize(id: "4x6in", name: "4 × 6 in", widthMM: 101.6, heightMM: 152.4)
    static let tenByFifteen = PaperSize(id: "10x15cm", name: "10 × 15 cm", widthMM: 100, heightMM: 150)
    static let fiveBySeven = PaperSize(id: "5x7in", name: "5 × 7 in", widthMM: 127, heightMM: 177.8)
    static let a4 = PaperSize(id: "a4", name: "A4", widthMM: 210, heightMM: 297)
    static let letter = PaperSize(id: "letter", name: "US Letter", widthMM: 215.9, heightMM: 279.4)

    static let all: [PaperSize] = [.fourBySix, .tenByFifteen, .fiveBySeven, .a4, .letter]
}

/// Tiles photos onto a page at true size. All values in millimetres.
struct SheetLayout: Equatable {
    let paper: PaperSize
    let isLandscape: Bool
    let pageSize: CGSize
    let photoRects: [CGRect]
    let footerRect: CGRect?

    var count: Int { photoRects.count }

    static let margin: CGFloat = 4
    static let gap: CGFloat = 3

    static func make(paper: PaperSize, photoSize: CGSize) -> SheetLayout {
        let portrait = CGSize(width: paper.widthMM, height: paper.heightMM)
        let landscape = CGSize(width: paper.heightMM, height: paper.widthMM)

        func grid(_ page: CGSize) -> (cols: Int, rows: Int) {
            let cols = Int(((page.width - 2 * margin + gap) / (photoSize.width + gap)).rounded(.down))
            let rows = Int(((page.height - 2 * margin + gap) / (photoSize.height + gap)).rounded(.down))
            return (max(cols, 0), max(rows, 0))
        }

        let p = grid(portrait), l = grid(landscape)
        let useLandscape = l.cols * l.rows > p.cols * p.rows
        let page = useLandscape ? landscape : portrait
        let (cols, rows) = useLandscape ? l : p

        let gridWidth = CGFloat(cols) * photoSize.width + CGFloat(max(cols - 1, 0)) * gap
        let gridHeight = CGFloat(rows) * photoSize.height + CGFloat(max(rows - 1, 0)) * gap
        let origin = CGPoint(x: (page.width - gridWidth) / 2, y: (page.height - gridHeight) / 2)

        var rects: [CGRect] = []
        for row in 0..<rows {
            for col in 0..<cols {
                rects.append(CGRect(
                    x: origin.x + CGFloat(col) * (photoSize.width + gap),
                    y: origin.y + CGFloat(row) * (photoSize.height + gap),
                    width: photoSize.width, height: photoSize.height
                ))
            }
        }

        let bottomSpace = page.height - (origin.y + gridHeight)
        let footer: CGRect? = bottomSpace >= 7
            ? CGRect(x: margin, y: page.height - bottomSpace / 2 - 2, width: page.width - 2 * margin, height: 4)
            : nil

        return SheetLayout(paper: paper, isLandscape: useLandscape, pageSize: page, photoRects: rects, footerRect: footer)
    }
}

// MARK: - Sheet rendering

enum SheetRenderer {
    /// Draws into the current UIKit context. `unitsPerMM` converts layout millimetres to context units.
    static func draw(layout: SheetLayout, photo: UIImage, footer: String?, unitsPerMM u: CGFloat, in ctx: CGContext) {
        func scaled(_ r: CGRect) -> CGRect { CGRect(x: r.minX * u, y: r.minY * u, width: r.width * u, height: r.height * u) }

        UIColor.white.setFill()
        ctx.fill(CGRect(x: 0, y: 0, width: layout.pageSize.width * u, height: layout.pageSize.height * u))
        ctx.interpolationQuality = .high

        for rect in layout.photoRects {
            photo.draw(in: scaled(rect))
        }

        // Hairline cut guides just outside each photo.
        ctx.setStrokeColor(UIColor(hex: 0xC9CDD3).cgColor)
        ctx.setLineWidth(0.15 * u)
        for rect in layout.photoRects {
            ctx.stroke(scaled(rect.insetBy(dx: -0.3, dy: -0.3)))
        }

        if let footer, let footerRect = layout.footerRect {
            let style = NSMutableParagraphStyle()
            style.alignment = .center
            let attributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 2.4 * u, weight: .medium),
                .foregroundColor: UIColor(hex: 0x8B92A0),
                .paragraphStyle: style,
            ]
            (footer as NSString).draw(in: scaled(footerRect), withAttributes: attributes)
        }
    }

    static func image(layout: SheetLayout, photo: UIImage, footer: String?, dpi: CGFloat) -> UIImage {
        let u = dpi / 25.4
        let size = CGSize(width: (layout.pageSize.width * u).rounded(), height: (layout.pageSize.height * u).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format).image { ctx in
            draw(layout: layout, photo: photo, footer: footer, unitsPerMM: u, in: ctx.cgContext)
        }
    }

    /// Vector page at true physical size (1 pt = 1/72 in).
    static func pdf(layout: SheetLayout, photo: UIImage, footer: String?, title: String) -> Data {
        let u: CGFloat = 72 / 25.4
        let bounds = CGRect(x: 0, y: 0, width: layout.pageSize.width * u, height: layout.pageSize.height * u)
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [kCGPDFContextTitle as String: title, kCGPDFContextCreator as String: "Passport Photo"]
        return UIGraphicsPDFRenderer(bounds: bounds, format: format).pdfData { ctx in
            ctx.beginPage()
            draw(layout: layout, photo: photo, footer: footer, unitsPerMM: u, in: ctx.cgContext)
        }
    }
}
