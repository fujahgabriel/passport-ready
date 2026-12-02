import UIKit

/// Prints a photo sheet at true physical size.
///
/// A page renderer (rather than handing over a PDF) is used because UIKit scales
/// PDFs to fit the printable area, which would shrink the photos.
@MainActor
final class PrintService: NSObject, UIPrintInteractionControllerDelegate {
    static let shared = PrintService()

    private var pageSizePoints: CGSize = .zero

    func print(layout: SheetLayout, photo: UIImage, footer: String?, jobName: String,
               completion: @escaping (Result<Bool, Error>) -> Void) {
        let u: CGFloat = 72 / 25.4
        pageSizePoints = CGSize(width: layout.pageSize.width * u, height: layout.pageSize.height * u)

        let info = UIPrintInfo.printInfo()
        info.outputType = .photo
        info.jobName = jobName
        info.orientation = layout.isLandscape ? .landscape : .portrait

        let controller = UIPrintInteractionController.shared
        controller.printInfo = info
        controller.delegate = self
        controller.printPageRenderer = SheetPageRenderer(layout: layout, photo: photo, footer: footer)
        controller.present(animated: true) { _, completed, error in
            if let error { completion(.failure(error)) } else { completion(.success(completed)) }
        }
    }

    nonisolated func printInteractionController(_ controller: UIPrintInteractionController,
                                                choosePaper paperList: [UIPrintPaper]) -> UIPrintPaper {
        let size = MainActor.assumeIsolated { pageSizePoints }
        // Paper sizes are always reported portrait.
        let portrait = CGSize(width: min(size.width, size.height), height: max(size.width, size.height))
        return UIPrintPaper.bestPaper(forPageSize: portrait, withPapersFrom: paperList)
    }
}

private final class SheetPageRenderer: UIPrintPageRenderer {
    let layout: SheetLayout
    let photo: UIImage
    let footer: String?

    init(layout: SheetLayout, photo: UIImage, footer: String?) {
        self.layout = layout
        self.photo = photo
        self.footer = footer
    }

    override var numberOfPages: Int { 1 }

    override func drawPage(at pageIndex: Int, in printableRect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        ctx.saveGState()
        // Draw relative to the physical paper, not the printable area, to keep true size.
        ctx.translateBy(x: paperRect.minX, y: paperRect.minY)
        SheetRenderer.draw(layout: layout, photo: photo, footer: footer, unitsPerMM: 72 / 25.4, in: ctx)
        ctx.restoreGState()
    }
}
