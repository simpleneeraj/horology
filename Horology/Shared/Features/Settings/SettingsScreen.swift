import SwiftUI
import DesignSystem
#if os(macOS)
import ServiceManagement
#endif

/// Settings: hourly chime, appearance, and the About credits.
struct SettingsScreen: View {
    @Environment(\.hPalette) private var palette
    @Environment(ProStore.self) private var pro

    // Chime preferences (AppStorage = tiny prefs that widgets don't need).
    @AppStorage("chimeEnabled") private var chimeEnabled = false
    @AppStorage("chimeHalfHourly") private var chimeHalfHourly = false
    @AppStorage("chimeQuietStart") private var quietStart = 22
    @AppStorage("chimeQuietEnd") private var quietEnd = 8
    /// "system" or "midnight" — read by the app roots to apply `.hTheme`.
    @AppStorage("appTheme") private var appTheme = HTheme.system.rawValue

    @State private var showPaywall = false
    #if os(macOS)
    @State private var launchAtLogin = false
    #endif

    var body: some View {
        Form {
            Section {
                // Midnight is a Pro look — the third contextual paywall
                // trigger (after the 4th clock and 3rd timer).
                Toggle("Midnight theme", isOn: midnightBinding)
            } header: {
                Text("Appearance")
            } footer: {
                Text("A deep, warm dark look designed for night owls.")
            }

            #if os(macOS)
            Section {
                Toggle("Open at login", isOn: $launchAtLogin)
            } header: {
                Text("Menu Bar")
            } footer: {
                Text("Keep the Horology clock in your menu bar, ready every time you log in.")
            }
            #endif

            Section {
                Toggle("Hourly chime", isOn: $chimeEnabled)
                if chimeEnabled {
                    Toggle("Also on the half hour", isOn: $chimeHalfHourly)
                    Stepper("Quiet from \(quietStart):00", value: $quietStart, in: 0...23)
                    Stepper("Quiet until \(quietEnd):00", value: $quietEnd, in: 0...23)
                }
            } header: {
                Text("Mindful time")
            } footer: {
                Text("A gentle bell on the hour. Quiet hours are respected, and chimes never break through Focus modes.")
            }

            Section("Developer") {
                NavigationLink("Design Gallery") { DesignGalleryView() }
            }

            Section {
                // GeoNames attribution — required by CC-BY 4.0.
                Text("City data © GeoNames.org, licensed CC-BY 4.0.")
                    .font(TypeScale.footnote)
                    .foregroundStyle(palette.textSecondary)
                Text("Horology never sends your data anywhere. Everything lives on this device.")
                    .font(TypeScale.footnote)
                    .foregroundStyle(palette.textSecondary)
            } header: {
                Text("About")
            }
        }
        .navigationTitle(Text("Settings"))
        .onChange(of: [chimeEnabled ? 1 : 0, chimeHalfHourly ? 1 : 0, quietStart, quietEnd]) {
            refreshChime()
        }
        .task { refreshChime() }
        #if os(macOS)
        .task { launchAtLogin = SMAppService.mainApp.status == .enabled }
        .onChange(of: launchAtLogin) { _, enabled in applyLaunchAtLogin(enabled) }
        #endif
        .sheet(isPresented: $showPaywall) {
            PaywallView(feature: .midnightTheme)
        }
    }

    #if os(macOS)
    private func applyLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            // Re-sync the toggle to the real state if the OS refused.
            launchAtLogin = SMAppService.mainApp.status == .enabled
        }
    }
    #endif

    /// Routes the toggle through the Pro gate: free users see the paywall
    /// instead of the theme flipping.
    private var midnightBinding: Binding<Bool> {
        Binding(
            get: { appTheme == HTheme.midnight.rawValue },
            set: { wantsMidnight in
                if wantsMidnight && !pro.isUnlocked(.midnightTheme) {
                    showPaywall = true
                } else {
                    appTheme = (wantsMidnight ? HTheme.midnight : HTheme.system).rawValue
                }
            }
        )
    }

    private func refreshChime() {
        let settings = AlarmScheduler.ChimeSettings(
            enabled: chimeEnabled,
            halfHourly: chimeHalfHourly,
            quietStart: quietStart,
            quietEnd: quietEnd
        )
        Task { await AlarmScheduler.refreshChime(settings) }
    }
}
