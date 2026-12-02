import XCTest
@testable import PassportPhoto

final class SpecCatalogTests: XCTestCase {
    func testIDsAreUnique() {
        let ids = SpecCatalog.all.map(\.id)
        XCTAssertEqual(ids.count, Set(ids).count)
    }

    func testSpecsAreInternallyConsistent() {
        for spec in SpecCatalog.all {
            XCTAssertLessThan(spec.headHeightMM.upperBound, spec.heightMM, spec.id)
            XCTAssertFalse(spec.backgrounds.isEmpty, spec.id)
            XCTAssertFalse(spec.backgrounds.contains(.original), spec.id)
            if let eye = spec.eyeLineFromBottomMM {
                XCTAssertLessThan(eye.upperBound, spec.heightMM, spec.id)
            }
            let target = spec.headTarget
            XCTAssertGreaterThanOrEqual(target.crownY, 0, "\(spec.id) head guide starts above the photo")
            XCTAssertLessThanOrEqual(target.chinY, spec.heightMM, "\(spec.id) head guide ends below the photo")
        }
    }

    func testConfiguredIDsExist() {
        XCTAssertNotNil(SpecCatalog.spec(id: AppConfig.defaultSpecID), "AppConfig.defaultSpecID isn't in specs.json")
        for id in AppConfig.popularSpecIDs {
            XCTAssertNotNil(SpecCatalog.spec(id: id), "AppConfig.popularSpecIDs: \(id) isn't in specs.json")
        }
    }

    func testBundledJSONLoaded() {
        XCTAssertGreaterThanOrEqual(SpecCatalog.all.count, 20, "specs.json failed to load; app fell back to the built-in spec")
    }

    func testSearch() {
        XCTAssertTrue(SpecCatalog.search("nigeria").contains { $0.id == "ng-passport" })
        XCTAssertTrue(SpecCatalog.search("visa").allSatisfy { $0.document == .visa })
        XCTAssertEqual(SpecCatalog.search("").count, SpecCatalog.all.count)
    }

    func testFlagEmoji() {
        XCTAssertEqual(SpecCatalog.spec(id: "us-passport")?.flag, "🇺🇸")
        XCTAssertEqual(SpecCatalog.spec(id: "icao")?.flag, "🌐")
    }
}

final class CropMathTests: XCTestCase {
    /// A face in a 3000×4000 photo: eyes at y=1500, chin at y=1900 → crown at y=1100 (head 800 px).
    private let face = FaceMetrics(
        faceRect: CGRect(x: 1200, y: 1250, width: 600, height: 700),
        eyeCenter: CGPoint(x: 1500, y: 1500),
        chinY: 1900, crownY: 1100, roll: 0, yaw: 0, captureQuality: 0.6
    )

    func testAutoFitHitsTargetForEverySpec() {
        for spec in SpecCatalog.all {
            let crop = CropMath.autoFit(face: face, spec: spec)
            let m = CropMath.measure(face: face, crop: crop, spec: spec)
            XCTAssertTrue(spec.headHeightMM.contains(m.headHeight), "\(spec.id): head \(m.headHeight)")
            XCTAssertEqual(m.horizontalOffset, 0, accuracy: 0.001, spec.id)
            XCTAssertTrue(m.headFullyVisible, spec.id)
            if let eye = spec.eyeLineFromBottomMM {
                XCTAssertTrue(eye.contains(m.eyeFromBottom), "\(spec.id): eyes \(m.eyeFromBottom)")
            }
        }
    }

    func testFillCoversFrame() {
        let spec = SpecCatalog.defaultSpec
        let size = CGSize(width: 3000, height: 4000)
        let crop = CropMath.fill(imageSize: size, spec: spec)
        XCTAssertTrue(CropMath.coversFrame(crop: crop, spec: spec, imageSize: size))

        // Fewer mm per source pixel = zoomed out, so the image no longer fills the frame.
        var zoomedOut = crop
        zoomedOut.mmPerPixel /= 2
        XCTAssertFalse(CropMath.coversFrame(crop: zoomedOut, spec: spec, imageSize: size))
    }

    func testGeometryPixelSizes() {
        let uk = SpecCatalog.spec(id: "gb-passport")!
        XCTAssertEqual(PhotoGeometry(spec: uk, dpi: 300).outputSize, CGSize(width: 413, height: 531))
        let us = SpecCatalog.defaultSpec
        XCTAssertEqual(PhotoGeometry(spec: us, pixelSize: PixelSize(width: 1200, height: 1200)).outputSize,
                       CGSize(width: 1200, height: 1200))
    }
}

final class SheetLayoutTests: XCTestCase {
    func testCommonLayouts() {
        let icao = CGSize(width: 35, height: 45)
        XCTAssertEqual(SheetLayout.make(paper: .fourBySix, photoSize: icao).count, 6)
        XCTAssertEqual(SheetLayout.make(paper: .fourBySix, photoSize: CGSize(width: 51, height: 51)).count, 2)
        XCTAssertGreaterThanOrEqual(SheetLayout.make(paper: .a4, photoSize: icao).count, 20)
    }

    func testRectsFitOnPageAndDoNotOverlap() {
        for paper in PaperSize.all {
            for spec in SpecCatalog.all {
                let layout = SheetLayout.make(paper: paper, photoSize: spec.sizeMM)
                XCTAssertGreaterThan(layout.count, 0, "\(spec.id) on \(paper.id)")
                let page = CGRect(origin: .zero, size: layout.pageSize)
                for (i, a) in layout.photoRects.enumerated() {
                    XCTAssertTrue(page.contains(a))
                    for b in layout.photoRects[(i + 1)...] {
                        XCTAssertFalse(a.intersects(b))
                    }
                }
            }
        }
    }
}

final class ComplianceTests: XCTestCase {
    func testNoFaceFails() {
        let checks = ComplianceChecker.evaluate(.init(
            analysis: .noFace, measurement: nil, spec: SpecCatalog.defaultSpec, background: .white, coversFrame: true
        ))
        XCTAssertEqual(checks.map(\.status), [.fail])
    }

    func testGoodPhotoPasses() {
        let spec = SpecCatalog.defaultSpec
        let face = FaceMetrics(faceRect: .zero, eyeCenter: CGPoint(x: 1500, y: 1500), chinY: 1900, crownY: 1100,
                               roll: 1, yaw: 2, captureQuality: 0.6)
        let crop = CropMath.autoFit(face: face, spec: spec)
        let checks = ComplianceChecker.evaluate(.init(
            analysis: FaceAnalysis(faceCount: 1, face: face, luminance: 0.6, lightingBalance: 0.9),
            measurement: CropMath.measure(face: face, crop: crop, spec: spec),
            spec: spec, background: .white, coversFrame: true
        ))
        XCTAssertTrue(checks.allSatisfy { $0.status == .pass }, checks.filter { $0.status != .pass }.map(\.title).description)
    }

    func testTiltAndBackgroundFlagged() {
        let spec = SpecCatalog.spec(id: "fr-passport")!
        let face = FaceMetrics(faceRect: .zero, eyeCenter: .init(x: 100, y: 100), chinY: 200, crownY: 0,
                               roll: 14, yaw: 0, captureQuality: nil)
        let checks = ComplianceChecker.evaluate(.init(
            analysis: FaceAnalysis(faceCount: 1, face: face, luminance: nil, lightingBalance: nil),
            measurement: nil, spec: spec, background: .white, coversFrame: true
        ))
        XCTAssertEqual(checks.first { $0.id == "tilt" }?.status, .fail)
        XCTAssertEqual(checks.first { $0.id == "background" }?.status, .warning)
    }
}

final class ExportTests: XCTestCase {
    func testJPEGRespectsSizeLimit() throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: CGSize(width: 1200, height: 1200), format: format).image { ctx in
            for i in 0..<400 {
                UIColor(hue: CGFloat(i % 37) / 37, saturation: 0.8, brightness: 0.9, alpha: 1).setFill()
                ctx.fill(CGRect(x: (i * 53) % 1200, y: (i * 97) % 1200, width: 37, height: 41))
            }
        }
        let data = try ExportService.jpegData(image, dpi: 300, maxKB: 240)
        XCTAssertLessThanOrEqual(data.count, 240 * 1024)

        let source = CGImageSourceCreateWithData(data as CFData, nil)!
        let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        XCTAssertEqual(props?[kCGImagePropertyDPIWidth] as? Int, 300)
    }

    func testPDFIsTrueSize() {
        let layout = SheetLayout.make(paper: .fourBySix, photoSize: CGSize(width: 35, height: 45))
        let photo = UIGraphicsImageRenderer(size: CGSize(width: 10, height: 10)).image { _ in }
        let data = SheetRenderer.pdf(layout: layout, photo: photo, footer: "Test", title: "Test")
        let doc = CGPDFDocument(CGDataProvider(data: data as CFData)!)!
        let box = doc.page(at: 1)!.getBoxRect(.mediaBox)
        XCTAssertEqual(box.width, 4 * 72, accuracy: 0.5)
        XCTAssertEqual(box.height, 6 * 72, accuracy: 0.5)
    }
}

final class SpecJSONTests: XCTestCase {
    private func json(head: String = "[32, 36]", backgrounds: String = "[\"white\"]") -> Data {
        Data("""
        { "version": 1, "specs": [ {
          "id": "xx-passport", "countryCode": "XX", "countryName": "Testland", "region": "europe",
          "document": "passport", "widthMM": 35, "heightMM": 45, "headHeightMM": \(head),
          "backgrounds": \(backgrounds), "digital": { "width": 700, "height": 900 }
        } ] }
        """.utf8)
    }

    func testDecodesMinimalEntry() throws {
        let specs = try SpecCatalog.decode(json())
        XCTAssertEqual(specs.count, 1)
        XCTAssertEqual(specs[0].headHeightMM, 32...36)
        XCTAssertNil(specs[0].eyeLineFromBottomMM)
        XCTAssertEqual(specs[0].digital?.pixelSize, PixelSize(width: 700, height: 900))
        XCTAssertEqual(specs[0].notes, [])
    }

    func testRejectsInvertedRange() {
        XCTAssertThrowsError(try SpecCatalog.decode(json(head: "[36, 32]"))) { error in
            XCTAssertEqual(error as? SpecError, .invalidRange(id: "xx-passport", field: "headHeightMM"))
        }
    }

    func testRejectsOriginalOnlyBackground() {
        XCTAssertThrowsError(try SpecCatalog.decode(json(backgrounds: "[\"original\"]"))) { error in
            XCTAssertEqual(error as? SpecError, .noBackgrounds(id: "xx-passport"))
        }
    }

    func testRejectsUnknownBackground() {
        XCTAssertThrowsError(try SpecCatalog.decode(json(backgrounds: "[\"purple\"]")))
    }
}

@MainActor
final class TipStoreTests: XCTestCase {
    func testDismissPersistsAndResetRestores() {
        let suite = "TipStoreTests"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)

        let store = TipStore(defaults: defaults)
        XCTAssertTrue(store.shouldShow(Tips.welcome))
        store.dismiss(Tips.welcome)
        XCTAssertFalse(store.shouldShow(Tips.welcome))
        XCTAssertFalse(TipStore(defaults: defaults).shouldShow(Tips.welcome), "dismissal should persist")

        store.tipsEnabled = false
        XCTAssertFalse(store.shouldShow(Tips.editorGestures))

        store.reset()
        XCTAssertTrue(store.shouldShow(Tips.welcome))
        XCTAssertTrue(store.tipsEnabled)
        defaults.removePersistentDomain(forName: suite)
    }
}

final class TipsContentTests: XCTestCase {
    /// Every check the checker can produce should tell people how to fix it.
    func testEveryCheckHasAFix() {
        let ids = ["face", "people", "head", "eyes", "center", "visible", "tilt", "facing",
                   "exposure", "shadows", "sharpness", "background", "coverage"]
        for id in ids {
            let check = ComplianceCheck(id: id, title: "", detail: "", status: .fail)
            XCTAssertNotNil(check.howToFix, "missing fix text for \(id)")
            XCTAssertNotEqual(check.remedy, .none, "missing remedy for \(id)")
        }
    }

    func testTipIDsAreUnique() {
        let tips = [Tips.welcome, Tips.chooseDocument, Tips.editorGestures, Tips.editorBackground,
                    Tips.exportWhere, Tips.exportDigital]
        XCTAssertEqual(Set(tips.map(\.id)).count, tips.count)
    }
}
