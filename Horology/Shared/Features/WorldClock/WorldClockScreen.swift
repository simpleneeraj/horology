import SwiftUI
import SwiftData
import DesignSystem
import TimeKit

/// The World Clock tab: the user's saved cities, ticking live. On macOS a live
/// day/night world map sits above the cards; iOS keeps the compact card list.
struct WorldClockScreen: View {
    @Environment(\.hPalette) private var palette
    @Environment(\.modelContext) private var modelContext
    @Environment(ProStore.self) private var pro
    @Query(sort: \ClockCityModel.sortOrder) private var savedClocks: [ClockCityModel]

    @AppStorage("clockFaceStyle") private var faceStyleRaw = ClockFaceStyle.digital.rawValue
    @State private var showAddCity = false
    @State private var showPaywall = false
    /// Loaded once to resolve saved city IDs to names/zones — small cost,
    /// reused for every card and every map pin.
    @State private var database: CityDatabase?

    private var faceStyle: ClockFaceStyle {
        ClockFaceStyle(rawValue: faceStyleRaw) ?? .digital
    }

    var body: some View {
        content
            .navigationTitle(Text("Clocks"))
            .toolbar {
                ToolbarItem {
                    Button("Add a City", systemImage: "plus") { requestAddCity() }
                }
                ToolbarItem {
                    facePicker
                }
            }
            .sheet(isPresented: $showAddCity) { AddCityView() }
            .sheet(isPresented: $showPaywall) {
                PaywallView(feature: .unlimitedClocks)
            }
            .task {
                if database == nil {
                    database = try? await Task.detached { try CityDatabase.bundled() }.value
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        #if os(macOS)
        macLayout
        #else
        if savedClocks.isEmpty {
            emptyState
        } else {
            clockList
        }
        #endif
    }

    private var emptyState: some View {
        HEmptyState(
            systemImage: "globe.asia.australia",
            title: "No clocks yet",
            message: "Add the cities your day revolves around.",
            actionTitle: "Add a City"
        ) { requestAddCity() }
    }

    // MARK: macOS — map hero + cards

    #if os(macOS)
    private var macLayout: some View {
        TimelineView(.periodic(from: .now, by: faceStyle == .analog ? 1 : 60)) { context in
            ScrollView {
                VStack(spacing: Spacing.lg) {
                    WorldMapView(cities: resolvedCities, now: context.date)
                    if savedClocks.isEmpty {
                        emptyState.frame(minHeight: 220)
                    } else {
                        LazyVStack(spacing: Spacing.md) {
                            ForEach(savedClocks) { saved in
                                card(for: saved, now: context.date)
                            }
                        }
                    }
                }
                .padding(Spacing.lg)
            }
            .background(palette.surfacePrimary)
        }
    }

    private var resolvedCities: [WorldMapView.ResolvedCity] {
        guard let database else { return [] }
        return savedClocks.compactMap { saved -> WorldMapView.ResolvedCity? in
            guard let city = database.city(id: saved.cityID), let zone = city.timeZone else {
                return nil
            }
            return WorldMapView.ResolvedCity(
                id: String(saved.cityID),
                name: saved.customLabel ?? city.name,
                latitude: city.latitude,
                longitude: city.longitude,
                timeZone: zone
            )
        }
    }
    #endif

    // MARK: iOS — card list

    private var clockList: some View {
        // One TimelineView drives every card, so all clocks tick together.
        TimelineView(.periodic(from: .now, by: faceStyle == .analog ? 1 : 60)) { context in
            ScrollView {
                LazyVStack(spacing: Spacing.md) {
                    ForEach(savedClocks) { saved in
                        card(for: saved, now: context.date)
                    }
                }
                .padding(Spacing.lg)
            }
        }
        .background(palette.surfacePrimary)
    }

    @ViewBuilder
    private func card(for saved: ClockCityModel, now: Date) -> some View {
        if let city = database?.city(id: saved.cityID) {
            ClockCard(
                city: city,
                customLabel: saved.customLabel,
                faceStyle: faceStyle,
                now: now
            )
            .contextMenu {
                Button("Remove", systemImage: "trash", role: .destructive) {
                    remove(saved)
                }
            }
        }
    }

    private var facePicker: some View {
        Picker("Clock face", selection: $faceStyleRaw) {
            Label("Digital", systemImage: "textformat.123")
                .tag(ClockFaceStyle.digital.rawValue)
            Label("Analog", systemImage: "clock")
                .tag(ClockFaceStyle.analog.rawValue)
        }
        .pickerStyle(.menu)
    }

    /// The Free tier includes 3 clocks; the 4th is the first contextual paywall
    /// moment (never shown on first launch — only when the user actually wants
    /// a 4th clock).
    private func requestAddCity() {
        if savedClocks.count >= ProStore.freeClockLimit && !pro.isUnlocked(.unlimitedClocks) {
            showPaywall = true
        } else {
            showAddCity = true
        }
    }

    private func remove(_ model: ClockCityModel) {
        modelContext.delete(model)
    }
}
