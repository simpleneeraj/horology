import SwiftUI
import SwiftData
import WidgetKit
import DesignSystem
import TimeKit

/// The "add a city" sheet: search 15k offline cities, tap to add.
///
/// The database (~15k rows) loads lazily the first time this sheet opens —
/// deliberately NOT at app launch, to keep cold start under the 400 ms
/// budget and to keep the Mac menu-bar process light.
struct AddCityView: View {
    @Environment(\.hPalette) private var palette
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \ClockCityModel.sortOrder) private var savedClocks: [ClockCityModel]

    @State private var database: CityDatabase?
    @State private var query = ""

    var body: some View {
        NavigationStack {
            content
                .navigationTitle(Text("Add a City"))
                .searchable(text: $query, prompt: Text("City name"))
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                    }
                }
        }
        .task {
            // `.task` runs when the sheet appears; loading off the main
            // actor keeps typing responsive even on the first open.
            if database == nil {
                database = try? await Task.detached { try CityDatabase.bundled() }.value
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if let database {
            let results = database.search(query)
            if query.isEmpty {
                HEmptyState(
                    systemImage: "magnifyingglass",
                    title: "Search 15,000 cities",
                    message: "Try the city your teammate, client, or family lives in."
                )
            } else if results.isEmpty {
                HEmptyState(
                    systemImage: "questionmark.circle",
                    title: "No matches",
                    message: "Check the spelling, or try the nearest big city."
                )
            } else {
                List(results) { city in
                    Button {
                        add(city)
                    } label: {
                        row(for: city)
                    }
                    .buttonStyle(.plain)
                }
                .listStyle(.plain)
            }
        } else {
            // Skeleton state while the database decodes (sub-second).
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func row(for city: City) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(city.name)
                    .font(TypeScale.body)
                    .foregroundStyle(palette.textPrimary)
                Text(city.localizedCountryName(locale: .current))
                    .font(TypeScale.footnote)
                    .foregroundStyle(palette.textSecondary)
            }
            Spacer()
            if let zone = city.timeZone {
                DigitalFaceView(date: .now, timeZone: zone)
            }
        }
        .frame(minHeight: Layout.minTouchTarget)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }

    private func add(_ city: City) {
        // Appending at the end: new clocks go below existing ones. The name
        // and zone are cached on the row so the menu bar can show pinned
        // clocks without loading this database.
        let nextOrder = (savedClocks.last?.sortOrder ?? -1) + 1
        modelContext.insert(ClockCityModel(
            cityID: city.id,
            sortOrder: nextOrder,
            cachedName: city.name,
            cachedTimeZoneID: city.timeZoneID
        ))
        // New pinned clock → the world-clock widget should know.
        WidgetCenter.shared.reloadAllTimelines()
        dismiss()
    }
}
