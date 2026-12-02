import SwiftUI

// MARK: - Buttons

/// The app's only button style. Pick a `Kind` by importance:
/// one `.primary` per screen, `.secondary` for alternatives, `.tertiary` for low-emphasis actions.
struct DSButtonStyle: ButtonStyle {
    enum Kind { case primary, secondary, tertiary }

    var kind: Kind = .primary
    var fullWidth = true
    var compact = false

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(compact ? DS.Typography.subheadline.weight(.semibold) : DS.Typography.button)
            .labelStyle(.titleAndIcon)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .frame(minHeight: compact ? 36 : DS.Size.buttonHeight)
            .padding(.horizontal, compact ? DS.Spacing.sm : DS.Spacing.lg)
            .foregroundStyle(foreground)
            .background(background, in: RoundedRectangle(cornerRadius: compact ? DS.Radius.sm : DS.Radius.md, style: .continuous))
            .overlay {
                if kind == .secondary {
                    RoundedRectangle(cornerRadius: compact ? DS.Radius.sm : DS.Radius.md, style: .continuous)
                        .strokeBorder(DS.Palette.border, lineWidth: 1)
                }
            }
            .contentShape(Rectangle())
            .opacity(isEnabled ? 1 : 0.45)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(DS.Motion.quick, value: configuration.isPressed)
    }

    private var foreground: Color {
        switch kind {
        case .primary: DS.Palette.onAccent
        case .secondary: DS.Palette.textPrimary
        case .tertiary: DS.Palette.accent
        }
    }

    private var background: Color {
        switch kind {
        case .primary: DS.Palette.accentFill
        case .secondary: DS.Palette.surface
        case .tertiary: DS.Palette.accentSoft
        }
    }
}

extension ButtonStyle where Self == DSButtonStyle {
    static var dsPrimary: DSButtonStyle { DSButtonStyle(kind: .primary) }
    static var dsSecondary: DSButtonStyle { DSButtonStyle(kind: .secondary) }
    static var dsTertiary: DSButtonStyle { DSButtonStyle(kind: .tertiary) }
    static var dsTertiaryCompact: DSButtonStyle { DSButtonStyle(kind: .tertiary, fullWidth: false, compact: true) }
}

/// Subtle press feedback for custom tappable surfaces (cards, tiles, swatches).
struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(DS.Motion.quick, value: configuration.isPressed)
    }
}

// MARK: - Card

struct DSCardModifier: ViewModifier {
    var padding: CGFloat = DS.Spacing.md

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(DS.Palette.surface, in: RoundedRectangle(cornerRadius: DS.Radius.lg, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: DS.Radius.lg, style: .continuous)
                    .strokeBorder(DS.Palette.border, lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.035), radius: 10, y: 3)
    }
}

extension View {
    func dsCard(padding: CGFloat = DS.Spacing.md) -> some View {
        modifier(DSCardModifier(padding: padding))
    }

    /// Small uppercase label used above headings.
    func overline() -> some View {
        self.font(DS.Typography.overline)
            .textCase(.uppercase)
            .tracking(1.2)
    }
}

// MARK: - Section header

struct SectionHeader: View {
    let title: String
    var subtitle: String?

    init(_ title: String, subtitle: String? = nil) {
        self.title = title
        self.subtitle = subtitle
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(DS.Typography.sectionTitle)
                .foregroundStyle(DS.Palette.textPrimary)
            if let subtitle {
                Text(subtitle)
                    .font(DS.Typography.subheadline)
                    .foregroundStyle(DS.Palette.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

// MARK: - Icon tile

struct IconTile: View {
    let systemName: String
    var tint: Color = DS.Palette.accent
    var background: Color = DS.Palette.accentSoft
    var size: CGFloat = DS.Size.iconTile

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(tint)
            .frame(width: size, height: size)
            .background(background, in: RoundedRectangle(cornerRadius: size * 0.3, style: .continuous))
            .accessibilityHidden(true)
    }
}

struct FlagTile: View {
    let flag: String
    var size: CGFloat = 44

    var body: some View {
        Text(flag)
            .font(.system(size: size * 0.6))
            .frame(width: size, height: size)
            .background(DS.Palette.surfaceSunken, in: RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
            .accessibilityHidden(true)
    }
}

// MARK: - Chips & status

struct InfoChip: View {
    let systemName: String
    let text: String
    var tint: Color = DS.Palette.textSecondary

    var body: some View {
        Label {
            Text(text).lineLimit(1)
        } icon: {
            Image(systemName: systemName)
        }
        .font(DS.Typography.caption)
        .foregroundStyle(tint)
        .padding(.horizontal, DS.Spacing.sm)
        .padding(.vertical, 6)
        .background(DS.Palette.surfaceSunken, in: Capsule())
    }
}

enum CheckStatus: Int, Comparable {
    case pass = 0, warning = 1, fail = 2

    static func < (lhs: CheckStatus, rhs: CheckStatus) -> Bool { lhs.rawValue < rhs.rawValue }

    var symbol: String {
        switch self {
        case .pass: "checkmark.circle.fill"
        case .warning: "exclamationmark.triangle.fill"
        case .fail: "xmark.octagon.fill"
        }
    }

    var color: Color {
        switch self {
        case .pass: DS.Palette.success
        case .warning: DS.Palette.warning
        case .fail: DS.Palette.danger
        }
    }

    var softColor: Color {
        switch self {
        case .pass: DS.Palette.successSoft
        case .warning: DS.Palette.warningSoft
        case .fail: DS.Palette.dangerSoft
        }
    }

    var label: String {
        switch self {
        case .pass: "Passed"
        case .warning: "Check"
        case .fail: "Fix"
        }
    }
}

struct StatusBadge: View {
    let status: CheckStatus
    var text: String?

    var body: some View {
        Label(text ?? status.label, systemImage: status.symbol)
            .font(DS.Typography.caption)
            .foregroundStyle(status.color)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(status.softColor, in: Capsule())
    }
}

// MARK: - Action tile

struct ActionTile: View {
    let systemName: String
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: DS.Spacing.xs) {
                Image(systemName: systemName)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(DS.Palette.accent)
                Text(title)
                    .font(DS.Typography.subheadline.weight(.semibold))
                    .foregroundStyle(DS.Palette.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, minHeight: 84)
            .background(DS.Palette.surface, in: RoundedRectangle(cornerRadius: DS.Radius.md, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: DS.Radius.md, style: .continuous)
                    .strokeBorder(DS.Palette.border, lineWidth: 1)
            )
        }
        .buttonStyle(PressableStyle())
    }
}

// MARK: - Flow layout

/// Wraps children onto new lines when they run out of horizontal space.
struct FlowLayout: Layout {
    var spacing: CGFloat = DS.Spacing.xs

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(maxWidth: proposal.width ?? .infinity, subviews: subviews)
        let width = rows.map(\.width).max() ?? 0
        let height = rows.reduce(0) { $0 + $1.height } + spacing * CGFloat(max(rows.count - 1, 0))
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = arrange(maxWidth: bounds.width, subviews: subviews)
        var y = bounds.minY
        for row in rows {
            var x = bounds.minX
            for index in row.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row { var indices: [Int] = []; var width: CGFloat = 0; var height: CGFloat = 0 }

    private func arrange(maxWidth: CGFloat, subviews: Subviews) -> [Row] {
        var rows: [Row] = [Row()]
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            let needed = rows[rows.count - 1].indices.isEmpty ? size.width : rows[rows.count - 1].width + spacing + size.width
            if needed > maxWidth, !rows[rows.count - 1].indices.isEmpty {
                rows.append(Row())
            }
            var row = rows[rows.count - 1]
            row.width = row.indices.isEmpty ? size.width : row.width + spacing + size.width
            row.height = max(row.height, size.height)
            row.indices.append(index)
            rows[rows.count - 1] = row
        }
        return rows
    }
}

// MARK: - Toast

struct ToastMessage: Identifiable, Equatable {
    let id = UUID()
    let text: String
    var symbol: String = "checkmark.circle.fill"
    var isError = false
}

private struct ToastHost: View {
    @Binding var message: ToastMessage?

    var body: some View {
        ZStack {
            if let message {
                Label(message.text, systemImage: message.symbol)
                    .font(DS.Typography.subheadline.weight(.semibold))
                    .foregroundStyle(message.isError ? DS.Palette.danger : DS.Palette.textPrimary)
                    .padding(.horizontal, DS.Spacing.md)
                    .padding(.vertical, DS.Spacing.sm)
                    .background(.regularMaterial, in: Capsule())
                    .shadow(color: .black.opacity(0.12), radius: 12, y: 4)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .task(id: message.id) {
                        try? await Task.sleep(for: .seconds(2.4))
                        self.message = nil
                    }
                    .accessibilityAddTraits(.updatesFrequently)
            }
        }
        .padding(.top, DS.Spacing.xs)
        .animation(DS.Motion.spring, value: message)
    }
}

extension View {
    func toast(_ message: Binding<ToastMessage?>) -> some View {
        overlay(alignment: .top) { ToastHost(message: message) }
    }
}

// MARK: - Share sheet

struct ShareItems: Identifiable {
    let id = UUID()
    let urls: [URL]
}

struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

#Preview("Components") {
    ScrollView {
        VStack(alignment: .leading, spacing: DS.Spacing.md) {
            SectionHeader("Section title", subtitle: "Supporting copy sits here")
            Button("Primary", systemImage: "camera.fill") {}.buttonStyle(.dsPrimary)
            Button("Secondary", systemImage: "photo") {}.buttonStyle(.dsSecondary)
            Button("Tertiary") {}.buttonStyle(.dsTertiary)
            FlowLayout {
                InfoChip(systemName: "ruler", text: "35 × 45 mm")
                InfoChip(systemName: "person.crop.square", text: "Head 32–36 mm")
                StatusBadge(status: .pass)
                StatusBadge(status: .warning)
                StatusBadge(status: .fail)
            }
            HStack { ActionTile(systemName: "printer", title: "Print") {}; ActionTile(systemName: "square.and.arrow.up", title: "Share") {} }
            Text("Card content").dsCard()
        }
        .padding()
    }
    .background(DS.Palette.background)
}
