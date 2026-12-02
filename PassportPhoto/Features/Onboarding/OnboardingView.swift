import SwiftUI

/// Short introduction shown on first launch (and from Settings).
struct OnboardingView: View {
    let onFinish: () -> Void

    @State private var page = 0
    private let pages = OnboardingContent.pages

    private var isLast: Bool { page == pages.count - 1 }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                if !isLast {
                    Button("Skip", action: onFinish)
                        .font(DS.Typography.subheadline.weight(.semibold))
                        .foregroundStyle(DS.Palette.textSecondary)
                        .frame(minWidth: DS.Size.minTapTarget, minHeight: DS.Size.minTapTarget)
                }
            }
            .frame(height: DS.Size.minTapTarget)
            .padding(.horizontal, DS.Spacing.md)

            TabView(selection: $page) {
                ForEach(Array(pages.enumerated()), id: \.offset) { index, item in
                    PageContent(page: item).tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .animation(DS.Motion.standard, value: page)

            PageDots(count: pages.count, current: page)
                .padding(.bottom, DS.Spacing.lg)

            Button(isLast ? "Get started" : "Next", systemImage: isLast ? "checkmark" : "arrow.right") {
                if isLast {
                    onFinish()
                } else {
                    withAnimation(DS.Motion.standard) { page += 1 }
                }
            }
            .buttonStyle(.dsPrimary)
            .padding(.horizontal, DS.Spacing.md)
            .padding(.bottom, DS.Spacing.md)
        }
        .background(DS.Palette.background.ignoresSafeArea())
        .sensoryFeedback(.selection, trigger: page)
    }
}

private struct PageContent: View {
    let page: OnboardingPage

    var body: some View {
        VStack(spacing: DS.Spacing.lg) {
            Spacer()
            ZStack {
                Circle()
                    .fill(DS.Palette.accentSoft)
                    .frame(width: 180, height: 180)
                Image(systemName: page.symbol)
                    .font(.system(size: 72, weight: .semibold))
                    .foregroundStyle(DS.Palette.accent)
                    .symbolRenderingMode(.hierarchical)
            }
            .accessibilityHidden(true)

            VStack(spacing: DS.Spacing.sm) {
                Text(page.title)
                    .font(DS.Typography.display)
                    .foregroundStyle(DS.Palette.textPrimary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                Text(page.message)
                    .font(DS.Typography.body)
                    .foregroundStyle(DS.Palette.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, DS.Spacing.lg)
            Spacer()
            Spacer()
        }
        .accessibilityElement(children: .combine)
    }
}

private struct PageDots: View {
    let count: Int
    let current: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<count, id: \.self) { index in
                Capsule()
                    .fill(index == current ? DS.Palette.accent : DS.Palette.border)
                    .frame(width: index == current ? 22 : 8, height: 8)
            }
        }
        .animation(DS.Motion.spring, value: current)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Page \(current + 1) of \(count)")
    }
}

#Preview {
    OnboardingView {}
}
