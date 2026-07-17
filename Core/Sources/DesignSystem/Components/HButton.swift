import SwiftUI

/// The four button styles Horology allows. No screen invents its own.
public enum HButtonKind {
    /// The one main action on a screen (amber, filled).
    case primary
    /// Supporting actions (tinted surface).
    case secondary
    /// Actions that delete or stop something (red).
    case destructive
    /// Low-emphasis actions that shouldn't shout (plain text).
    case quiet
}

/// The standard button.
///
/// ```swift
/// HButton("Start Focus", systemImage: "play.fill") { store.start() }
/// HButton("Delete", kind: .destructive) { store.delete() }
/// ```
public struct HButton: View {
    @Environment(\.hPalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let title: LocalizedStringKey
    private let systemImage: String?
    private let kind: HButtonKind
    private let action: () -> Void

    public init(
        _ title: LocalizedStringKey,
        systemImage: String? = nil,
        kind: HButtonKind = .primary,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.kind = kind
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.sm) {
                if let systemImage {
                    Image(systemName: systemImage)
                }
                Text(title)
            }
            .font(TypeScale.headline)
            .padding(.horizontal, Spacing.lg)
            // 44pt is the HIG minimum touch target — never smaller.
            .frame(minHeight: Layout.minTouchTarget)
            .frame(maxWidth: kind == .quiet ? nil : .infinity)
            .foregroundStyle(foreground)
            .background(background)
            .hCornerRadius(Radius.control)
        }
        .buttonStyle(.plain)
        .animation(Motion.snappy(reduceMotion: reduceMotion), value: kind)
    }

    private var foreground: Color {
        switch kind {
        case .primary: palette.textOnAccent
        case .secondary: palette.textPrimary
        case .destructive: Color.white
        case .quiet: palette.accent
        }
    }

    private var background: Color {
        switch kind {
        case .primary: palette.accent
        case .secondary: palette.surfaceTertiary
        case .destructive: palette.critical
        case .quiet: Color.clear
        }
    }
}

#Preview("HButton kinds") {
    VStack(spacing: Spacing.md) {
        HButton("Start Focus", systemImage: "play.fill") {}
        HButton("Add City", kind: .secondary) {}
        HButton("Stop Session", kind: .destructive) {}
        HButton("Maybe Later", kind: .quiet) {}
    }
    .padding(Spacing.lg)
}
