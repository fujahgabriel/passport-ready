import SwiftUI

struct SpecPickerView: View {
    let selectedID: String
    let onSelect: (PhotoSpec) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(TipStore.self) private var tips
    @State private var query = ""

    private var results: [PhotoSpec] { SpecCatalog.search(query) }

    var body: some View {
        NavigationStack {
            List {
                if query.isEmpty, tips.shouldShow(Tips.chooseDocument) {
                    Section {
                        TipCard(tip: Tips.chooseDocument)
                            .listRowInsets(EdgeInsets())
                            .listRowBackground(Color.clear)
                    }
                }
                if query.isEmpty {
                    Section("Popular") {
                        ForEach(SpecCatalog.popular) { row($0) }
                    }
                }
                ForEach(SpecCatalog.grouped(results), id: \.region) { group in
                    Section(group.region.title) {
                        ForEach(group.specs) { row($0) }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(DS.Palette.background)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search country, e.g. Nigeria")
            .overlay {
                if results.isEmpty { ContentUnavailableView.search(text: query) }
            }
            .navigationTitle("Photo size")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func row(_ spec: PhotoSpec) -> some View {
        Button {
            onSelect(spec)
            dismiss()
        } label: {
            HStack(spacing: DS.Spacing.sm) {
                FlagTile(flag: spec.flag, size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(spec.countryName)
                        .font(DS.Typography.headline)
                        .foregroundStyle(DS.Palette.textPrimary)
                    Text("\(spec.document.title) · \(spec.sizeLabel)")
                        .font(DS.Typography.subheadline)
                        .foregroundStyle(DS.Palette.textSecondary)
                }
                Spacer()
                if spec.id == selectedID {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(DS.Palette.accent)
                        .accessibilityLabel("Selected")
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .listRowBackground(DS.Palette.surface)
    }
}

#Preview {
    SpecPickerView(selectedID: "us-passport") { _ in }
        .environment(TipStore())
}
