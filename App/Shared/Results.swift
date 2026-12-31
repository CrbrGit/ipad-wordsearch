import SwiftUI

struct Milestone: Identifiable {
    let title: LocalizedStringResource
    let isReached: Bool
    var id: String { title.key }
}

/// The page of results: figures, milestones and the latest games. Computed from the results on this iPad; nothing extra is recorded.
struct ResultsLayout: View {
    let figures: [Figure]
    let milestones: [Milestone]
    let head: [LocalizedStringResource]
    let rows: [Row]

    struct Row: Identifiable {
        let id: String
        let date: Double
        let cells: [Text]
    }

    var body: some View {
        ScrollView {
            if rows.isEmpty {
                ContentUnavailableView("No results yet", systemImage: "trophy", description: Text("Your results will appear here.")).padding(.top, 120)
            } else {
                VStack(spacing: 20) {
                    VStack(alignment: .leading, spacing: 18) {
                        HStack(spacing: 36) { ForEach(figures.indices, id: \.self) { figures[$0] } }
                        Text("Milestones").font(.headline)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 230), alignment: .leading)], alignment: .leading, spacing: 12) {
                            ForEach(milestones) { milestone in
                                Label { Text(milestone.title) } icon: { Image(systemName: milestone.isReached ? "star.fill" : "star").foregroundStyle(milestone.isReached ? .orange : .secondary) }
                                    .foregroundStyle(milestone.isReached ? .primary : .secondary)
                                    .accessibilityValue(milestone.isReached ? Text("Reached") : Text("Not reached yet"))
                            }
                        }
                        .font(.subheadline)
                    }
                    .panel()
                    Grid(alignment: .trailing, horizontalSpacing: 12, verticalSpacing: 12) {
                        GridRow {
                            Text("Date").frame(maxWidth: .infinity, alignment: .leading)
                            ForEach(head.indices, id: \.self) { Text(head[$0]) }
                        }
                        .font(.caption).foregroundStyle(.secondary)
                        ForEach(rows.prefix(100)) { row in
                            Divider()
                            GridRow {
                                Text(Date(timeIntervalSince1970: row.date / 1000), format: .dateTime.day().month(.abbreviated)).frame(maxWidth: .infinity, alignment: .leading)
                                ForEach(row.cells.indices, id: \.self) { row.cells[$0].monospacedDigit() }
                            }
                            .accessibilityElement(children: .combine)
                            .accessibilityIdentifier("result-\(row.id)")
                        }
                    }
                    .panel()
                }
                .padding(20)
            }
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("Results")
    }
}

extension View {
    func panel() -> some View {
        padding(20).frame(maxWidth: .infinity, alignment: .leading).background(Color(uiColor: .secondarySystemGroupedBackground), in: .rect(cornerRadius: 22))
    }
}

/// The wide card at the top of the first page.
struct DailyCard<Picture: View>: View {
    let title: LocalizedStringResource
    var subtitle: LocalizedStringResource?
    let state: Text
    let isDone: Bool
    let action: () -> Void
    @ViewBuilder let picture: Picture

    var body: some View {
        Button(action: action) {
            HStack(spacing: 24) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(.now, format: .dateTime.weekday(.wide).day().month(.wide)).font(.subheadline)
                    Text(title).font(.title.bold())
                    if let subtitle { Text(subtitle).font(.subheadline) }
                    HStack(spacing: 6) {
                        if isDone { Image(systemName: "checkmark.circle.fill") }
                        state
                    }
                    .font(.subheadline.weight(.semibold))
                }
                Spacer(minLength: 0)
                picture.accessibilityHidden(true)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 28).padding(.vertical, 20)
            .frame(maxWidth: .infinity, minHeight: 160)
            .background(LinearGradient(colors: [Color(hex: 0x1F5A86), Color(hex: 0x2B8A72)], startPoint: .leading, endPoint: .trailing), in: .rect(cornerRadius: 26))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("daily")
    }
}
