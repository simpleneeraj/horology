import SwiftUI
import DesignSystem

/// Settings: hourly chime, appearance, and the About credits.
struct SettingsScreen: View {
    @Environment(\.hPalette) private var palette

    // Chime preferences (AppStorage = tiny prefs that widgets don't need).
    @AppStorage("chimeEnabled") private var chimeEnabled = false
    @AppStorage("chimeHalfHourly") private var chimeHalfHourly = false
    @AppStorage("chimeQuietStart") private var quietStart = 22
    @AppStorage("chimeQuietEnd") private var quietEnd = 8

    var body: some View {
        Form {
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
