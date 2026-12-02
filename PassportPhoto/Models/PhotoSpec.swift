import CoreGraphics
import Foundation
import UIKit

enum DocumentType: String, CaseIterable, Hashable, Decodable {
    case passport, visa, idCard, residencePermit, biometric

    var title: String {
        switch self {
        case .passport: "Passport"
        case .visa: "Visa"
        case .idCard: "ID card"
        case .residencePermit: "Residence permit"
        case .biometric: "Biometric photo"
        }
    }
}

enum Region: String, CaseIterable, Identifiable, Hashable, Decodable {
    case international, africa, americas, asiaPacific, europe, middleEast

    var id: String { rawValue }

    var title: String {
        switch self {
        case .international: "International"
        case .africa: "Africa"
        case .americas: "Americas"
        case .asiaPacific: "Asia & Pacific"
        case .europe: "Europe"
        case .middleEast: "Middle East"
        }
    }
}

enum BackgroundOption: String, CaseIterable, Identifiable, Hashable, Decodable {
    case original, white, offWhite, lightGrey, lightBlue

    var id: String { rawValue }

    var title: String {
        switch self {
        case .original: "Original"
        case .white: "White"
        case .offWhite: "Off-white"
        case .lightGrey: "Light grey"
        case .lightBlue: "Light blue"
        }
    }

    /// The flat colour painted behind the person. `nil` keeps the photo's own background.
    var uiColor: UIColor? {
        switch self {
        case .original: nil
        case .white: UIColor(hex: 0xFFFFFF)
        case .offWhite: UIColor(hex: 0xF4F2EC)
        case .lightGrey: UIColor(hex: 0xE2E4E7)
        case .lightBlue: UIColor(hex: 0xDCE7F3)
        }
    }
}

struct PixelSize: Hashable {
    let width: Int
    let height: Int
}

/// Requirements for a digital (upload) version of the photo.
struct DigitalSpec: Hashable {
    let pixelSize: PixelSize
    let maxFileKB: Int?
}

/// One country + document photo requirement. All distances are millimetres;
/// vertical distances for the eye line are measured from the bottom edge.
struct PhotoSpec: Identifiable, Hashable {
    let id: String
    let countryCode: String
    let countryName: String
    let region: Region
    let document: DocumentType
    let widthMM: Double
    let heightMM: Double
    /// Crown (top of hair) to chin.
    let headHeightMM: ClosedRange<Double>
    let eyeLineFromBottomMM: ClosedRange<Double>?
    /// Accepted backgrounds; the first is the recommended one.
    let backgrounds: [BackgroundOption]
    let digital: DigitalSpec?
    let notes: [String]
    let inchesLabel: String?

    var title: String { "\(countryName) \(document.title.lowercased())" }

    var flag: String {
        guard countryCode.count == 2 else { return "🌐" }
        return countryCode.uppercased().unicodeScalars
            .compactMap { UnicodeScalar(127_397 + $0.value) }
            .map(String.init)
            .joined()
    }

    var sizeMM: CGSize { CGSize(width: widthMM, height: heightMM) }
    var aspectRatio: CGFloat { widthMM / heightMM }
    var recommendedBackground: BackgroundOption { backgrounds.first ?? .white }

    var sizeLabel: String {
        "\(Self.format(widthMM)) × \(Self.format(heightMM)) mm"
    }

    /// e.g. "2 × 2 in (51 × 51 mm)" or "35 × 45 mm".
    var fullSizeLabel: String {
        if let inchesLabel { return "\(inchesLabel) (\(sizeLabel))" }
        return sizeLabel
    }

    var headLabel: String { "Head \(Self.format(headHeightMM)) mm" }

    var backgroundLabel: String {
        backgrounds.filter { $0 != .original }.map(\.title).joined(separator: " or ")
    }

    static func format(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...1)))
    }

    static func format(_ range: ClosedRange<Double>) -> String {
        "\(format(range.lowerBound))–\(format(range.upperBound))"
    }
}

/// Where the head should sit in a finished photo, in millimetres from the top-left corner.
struct HeadTarget: Equatable {
    let crownY: Double
    let chinY: Double
    let eyeY: Double
    let centerX: Double
    var height: Double { chinY - crownY }
}

extension PhotoSpec {
    /// Fraction of head height (crown → chin) at which the eyes sit. Used both to
    /// estimate the crown from detected landmarks and to place the head guide.
    static let eyeFractionFromCrown = 0.5

    var headTarget: HeadTarget {
        let head = (headHeightMM.lowerBound + headHeightMM.upperBound) / 2
        let crown: Double
        if let eye = eyeLineFromBottomMM {
            let eyeFromTop = heightMM - (eye.lowerBound + eye.upperBound) / 2
            crown = eyeFromTop - head * Self.eyeFractionFromCrown
        } else {
            // Slightly less space above the head than below the chin.
            crown = (heightMM - head) * 0.42
        }
        return HeadTarget(
            crownY: crown,
            chinY: crown + head,
            eyeY: crown + head * Self.eyeFractionFromCrown,
            centerX: widthMM / 2
        )
    }
}
