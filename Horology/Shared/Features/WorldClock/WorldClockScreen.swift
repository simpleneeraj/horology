import SwiftUI
import SwiftData
import DesignSystem
import TimeKit

/// The World Clock tab: the user's saved cities, ticking live.
struct WorldClockScreen: View {
    @Environment(\.hPalette) private var palette
    @Environment(\.modelContext) private var modelContext
    @Environment(ProStore.self) private var pro
    @Query(sort: \ClockCityModel.sortOrder) private var savedClocks: [ClockCityModel]

    @AppStorage("clockFaceStyle") private var faceStyleRaw = ClockFaceStyle.digital.rawValue
    @State private var showAddCity = false
    @State private var showPaywall = false
    /// Loaded once to resolve saved city IDs to names/zones — small cost,
    /// reused for every card.
    @State private var database: CityDatabase?

    private var faceStyle: ClockFaceStyle {
        ClockFaceStyle(rawValue: faceStyleRaw) ?? .digital
    }

    var body: some View {
        Group {
            if savedClocks.isEmpty {
                HEmptyState(
                    systemImage: "globe.asia.australia",
                    title: "No clocks yet",
                    message: "Add the cities your day revolves around.",
                    actionTitle: "Add a City"
                ) { requestAddCity() }
            } else {
                clockList
            }
        }
        .navigationTitle(Text("Clocks"))
        .toolbar {
            ToolbarItem {
                Button {
                    requestAddCity()
                } label: {
                    Label("Add a City", systemImage: "plus")
                }
            }
            ToolbarItem {
                facePicker
            }
        }
        .sheet(isPresented: $showAddCity) { AddCityView() }
        .sheet(isPresented: $showPaywall) {
            // Checkpoint 11 swaps this stub for the real paywall.
            PaywallPlaceholderView(feature: .unlimitedClocks)
        }
        .task {
            if database == nil {
                database = try? await Task.detached { try CityDatabase.bundled() }.value
            }
        }
    }

    private var clockList: some View {
        // One TimelineView drives every card, so all clocks tick together.
        // Seconds matter only for the analog face; the digital list can
        // wake once a minute and save battery.
        TimelineView(.periodic(from: .now, by: faceStyle == .analog ? 1 : 60)) { context in
            ScrollView {
                LazyVStack(spacing: Spacing.md) {
                    ForEach(savedClocks) { saved in
                        if let city = database?.city(id: saved.cityID) {
                            ClockCard(
                                city: city,
                                customLabel: saved.customLabel,
                                faceStyle: faceStyle,
                                now: context.date
                            )
                            .contextMenu {
                                Button(role: .destructive) {
                                    remove(saved)
                                } label: {
                                    Label("Remove", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
                .padding(Spacing.lg)
            }
        }
        .background(palette.surfacePrimary)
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

    /// The Free tier includes 3 clocks; the 4th is the first contextual
    /// paywall moment (never shown on first launch — only when the user
    /// actually wants a 4th clock).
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

/// Temporary stand-in until StoreKit lands in Checkpoint 11.
struct PaywallPlaceholderView: View {
    @Environment(\.hPalette) private var palette
    @Environment(\.dismiss) private var dismiss
    let feature: ProFeature

    var body: some View {
        VStack(spacing: Spacing.lg) {
            HSectionHeader("Horology Pro")
            HPaywallRow(
                systemImage: "globe",
                title: "Unlimited clocks",
                subtitle: "Every city your day touches."
            )
            HButton("Coming Soon", kind: .secondary) { dismiss() }
                .padding(.horizontal, Spacing.lg)
        }
        .padding(.vertical, Spacing.xxl)
        .presentationDetents([.medium])
    }
}
