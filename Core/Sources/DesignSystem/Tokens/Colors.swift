import SwiftUI

/// Horology's visual themes.
///
/// `system` follows the OS light/dark appearance (the color assets carry
/// both variants and switch automatically). `midnight` is Horology's
/// signature look — a deep, warm near-black used for marketing screenshots
/// and loved by night owls. Asset catalogs only know light/dark, so Midnight
/// is implemented as a *palette swap* via `HPalette` below.
public enum HTheme: String, CaseIterable, Sendable {
    case system
    case midnight
}

/// The single source of truth for every color in the app.
///
/// Views never write `Color(red:green:blue:)` or hex values — they ask the
/// palette: `palette.accent`, `palette.surfacePrimary`, … The palette decides
/// which asset to load based on the active theme. Swap the theme, and every
/// screen recolors itself.
public struct HPalette: Equatable, Sendable {
    public let theme: HTheme

    public init(theme: HTheme = .system) {
        self.theme = theme
    }

    // Loads a named color from this package's asset catalog.
    // `.module` = "the DesignSystem bundle", not the app's bundle.
    private func asset(_ name: String, midnight midnightName: String? = nil) -> Color {
        if theme == .midnight, let midnightName {
            return Color(midnightName, bundle: .module)
        }
        return Color(name, bundle: .module)
    }

    /// The one warm amber that identifies Horology (#E8A33D family).
    public var accent: Color { asset("accent", midnight: "midnightAccent") }
    /// Text/symbols placed ON TOP of the accent color. Amber is a light
    /// color, so near-black gives the required 4.5:1 contrast.
    public var textOnAccent: Color { Color.black.opacity(0.88) }

    public var surfacePrimary: Color { asset("surfacePrimary", midnight: "midnightSurfacePrimary") }
    public var surfaceSecondary: Color { asset("surfaceSecondary", midnight: "midnightSurfaceSecondary") }
    public var surfaceTertiary: Color { asset("surfaceTertiary", midnight: "midnightSurfaceTertiary") }

    public var textPrimary: Color { asset("textPrimary", midnight: "midnightTextPrimary") }
    public var textSecondary: Color { asset("textSecondary", midnight: "midnightTextSecondary") }
    public var textTertiary: Color { asset("textTertiary", midnight: "midnightTextTertiary") }

    /// Success states and the streak flame.
    public var positive: Color { asset("positive") }
    /// "Heads up" states (meeting ending soon).
    public var warning: Color { asset("warning") }
    /// Errors and destructive actions.
    public var critical: Color { asset("critical") }
    /// Focus sessions everywhere: the ring, heatmap, day-ring arcs.
    public var focusGreen: Color { asset("focusGreen") }
    /// Meetings everywhere: countdowns, day-ring arcs.
    public var meetingBlue: Color { asset("meetingBlue") }

    /// The 5-step heatmap ramp. Level 0 = no activity … 4 = 2h+ focused.
    /// The Midnight ramp deliberately runs charcoal → amber-green.
    public func heatmap(level: Int) -> Color {
        let clamped = min(max(level, 0), 4)
        return asset("heatmapLevel\(clamped)", midnight: "midnightHeatmapLevel\(clamped)")
    }
}

// MARK: - Environment plumbing

/// How views receive the palette: SwiftUI's environment.
/// Set once at the app root with `.hTheme(.midnight)`; read anywhere with
/// `@Environment(\.hPalette) var palette`.
private struct HPaletteKey: EnvironmentKey {
    static let defaultValue = HPalette()
}

extension EnvironmentValues {
    public var hPalette: HPalette {
        get { self[HPaletteKey.self] }
        set { self[HPaletteKey.self] = newValue }
    }
}

extension View {
    /// Applies a Horology theme to this view tree.
    public func hTheme(_ theme: HTheme) -> some View {
        environment(\.hPalette, HPalette(theme: theme))
    }
}
