import Foundation

/// Photo requirements, loaded from `Resources/specs.json`.
///
/// To add or change a country, edit the JSON. No Swift needed.
/// See docs/CUSTOMIZING.md for the schema. `SpecCatalogTests` validates every entry.
enum SpecCatalog {
    static let all: [PhotoSpec] = load()

    static let defaultSpec: PhotoSpec = all.first { $0.id == AppConfig.defaultSpecID } ?? all[0]

    static var popular: [PhotoSpec] { AppConfig.popularSpecIDs.compactMap(spec(id:)) }

    static func spec(id: String) -> PhotoSpec? { all.first { $0.id == id } }

    static func grouped(_ specs: [PhotoSpec]) -> [(region: Region, specs: [PhotoSpec])] {
        Region.allCases.compactMap { region in
            let items = specs.filter { $0.region == region }
                .sorted { ($0.countryName, $0.document.title) < ($1.countryName, $1.document.title) }
            return items.isEmpty ? nil : (region, items)
        }
    }

    static func search(_ query: String) -> [PhotoSpec] {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return all }
        return all.filter {
            $0.countryName.localizedCaseInsensitiveContains(q)
                || $0.document.title.localizedCaseInsensitiveContains(q)
                || $0.countryCode.caseInsensitiveCompare(q) == .orderedSame
                || $0.sizeLabel.contains(q)
        }
    }

    // MARK: Loading

    static func load(from bundle: Bundle = .main) -> [PhotoSpec] {
        guard let url = bundle.url(forResource: "specs", withExtension: "json"),
              let data = try? Data(contentsOf: url) else {
            assertionFailure("specs.json is missing from the app bundle")
            return [fallback]
        }
        do {
            let specs = try decode(data)
            return specs.isEmpty ? [fallback] : specs
        } catch {
            assertionFailure("specs.json is invalid: \(error)")
            return [fallback]
        }
    }

    static func decode(_ data: Data) throws -> [PhotoSpec] {
        try JSONDecoder().decode(SpecFile.self, from: data).specs.map(PhotoSpec.init(entry:))
    }

    /// Used only if specs.json can't be read, so the app still works.
    static let fallback = PhotoSpec(
        id: "icao", countryCode: "", countryName: "International", region: .international, document: .biometric,
        widthMM: 35, heightMM: 45, headHeightMM: 32...36, eyeLineFromBottomMM: nil,
        backgrounds: [.lightGrey, .white], digital: nil, notes: [], inchesLabel: nil
    )
}

// MARK: - JSON schema

/// Top level of specs.json.
struct SpecFile: Decodable {
    let version: Int
    let specs: [Entry]

    struct Entry: Decodable {
        let id: String
        /// ISO 3166-1 alpha-2 code, used for the flag. Empty for international specs.
        let countryCode: String
        let countryName: String
        let region: Region
        let document: DocumentType
        let widthMM: Double
        let heightMM: Double
        /// [min, max] crown-to-chin height.
        let headHeightMM: [Double]
        /// [min, max] eye height measured from the bottom edge. Optional.
        let eyeLineFromBottomMM: [Double]?
        /// Accepted backgrounds, recommended first.
        let backgrounds: [BackgroundOption]
        let digital: Digital?
        let notes: [String]?
        let inchesLabel: String?
    }

    struct Digital: Decodable {
        let width: Int
        let height: Int
        let maxFileKB: Int?
    }
}

enum SpecError: LocalizedError, Equatable {
    case invalidRange(id: String, field: String)
    case invalidSize(id: String)
    case noBackgrounds(id: String)

    var errorDescription: String? {
        switch self {
        case let .invalidRange(id, field): "\(id): \(field) must be [min, max] with min ≤ max"
        case let .invalidSize(id): "\(id): widthMM and heightMM must be greater than 0"
        case let .noBackgrounds(id): "\(id): list at least one background other than \"original\""
        }
    }
}

extension PhotoSpec {
    init(entry e: SpecFile.Entry) throws {
        func range(_ values: [Double], _ field: String) throws -> ClosedRange<Double> {
            guard values.count == 2, values[0] <= values[1], values[0] >= 0 else {
                throw SpecError.invalidRange(id: e.id, field: field)
            }
            return values[0]...values[1]
        }
        guard e.widthMM > 0, e.heightMM > 0 else { throw SpecError.invalidSize(id: e.id) }
        let backgrounds = e.backgrounds.filter { $0 != .original }
        guard !backgrounds.isEmpty else { throw SpecError.noBackgrounds(id: e.id) }

        self.init(
            id: e.id,
            countryCode: e.countryCode,
            countryName: e.countryName,
            region: e.region,
            document: e.document,
            widthMM: e.widthMM,
            heightMM: e.heightMM,
            headHeightMM: try range(e.headHeightMM, "headHeightMM"),
            eyeLineFromBottomMM: try e.eyeLineFromBottomMM.map { try range($0, "eyeLineFromBottomMM") },
            backgrounds: backgrounds,
            digital: e.digital.map { DigitalSpec(pixelSize: PixelSize(width: $0.width, height: $0.height), maxFileKB: $0.maxFileKB) },
            notes: e.notes ?? [],
            inchesLabel: e.inchesLabel
        )
    }
}
