import SwiftUI
import SwiftData
import WidgetKit
import DesignSystem
import TimeKit

/// The "add a city" sheet: search 15k offline cities, tap to add.
///
/// The database (~15k rows) loads lazily the first time this sheet opens —
/// deliberately NOT at app launch, to keep cold start under the 400 ms budget
/// and to keep the Mac menu-bar process light.
///
/// Search uses an explicit `TextField` rather than `.searchable`: inside a
/// sheet the `.searchable` binding does not reliably update on macOS, which is
/// why the city list came up empty there. A plain field behaves identically on
/// both platforms.
struct AddCityView: View {
    @Environment(\.hPalette) private var palette
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \ClockCityModel.sortOrder) private var savedClocks: [ClockCityModel]

    @State private var database: CityDatabase?
    @State private var loadFailed = false
    @State private var query = ""
    @FocusState private var searchFocused: Bool

    var body: some View {
        VStack(spacing: Spacing.md) {
            header
            searchField
            content
        }
        .padding(Spacing.lg)
        .frame(minWidth: 480, minHeight: 520)
        .background(palette.surfacePrimary)
        .task {
            // `.task` runs when the sheet appears; loading off the main actor
            // keeps typing responsive even on the first open.
            if database == nil {
                if let loaded = try? await Task.detached(operation: { try CityDatabase.bundled() }).value {
                    database = loaded
                } else {
                    loadFailed = true
                }
            }
            searchFocused = true
        }
    }

    // MARK: Header

    private var header: some View {
        HStack {
            Text("Choose a City")
                .font(TypeScale.title2)
                .foregroundStyle(palette.textPrimary)
            Spacer()
            Button("Close", systemImage: "xmark") { dismiss() }
                .labelStyle(.iconOnly)
                .buttonStyle(.glass)
                .controlSize(.large)
        }
    }

    // MARK: Search field (explicit — fixes the empty-list bug on macOS)

    private var searchField: some View {
        HStack(spacing: Spacing.sm) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(palette.textSecondary)
            TextField("City name", text: $query)
                .textFieldStyle(.plain)
                .font(TypeScale.body)
                .foregroundStyle(palette.textPrimary)
                .focused($searchFocused)
                .submitLabel(.search)
            if !query.isEmpty {
                Button("Clear", systemImage: "xmark.circle.fill") { query = "" }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.plain)
                    .foregroundStyle(palette.textTertiary)
            }
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.sm)
        .frame(minHeight: Layout.minTouchTarget)
        .glassEffect(.regular, in: .rect(cornerRadius: Radius.control))
    }

    // MARK: Results

    @ViewBuilder
    private var content: some View {
        if loadFailed {
            HEmptyState(
                systemImage: "exclamationmark.triangle",
                title: "Couldn't load cities",
                message: "Close and reopen this window to try again."
            )
        } else if let database {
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
                    .listRowBackground(Color.clear)
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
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
