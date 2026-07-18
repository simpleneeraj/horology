import SwiftUI
import UserNotifications
import DesignSystem

/// The first-launch welcome: three short pages, ends IN the app.
///
/// Hard rule from the spec: no paywall here, ever. First launch is for
/// falling in love with the product; paywalls appear later, contextually,
/// when a free limit is actually reached.
struct OnboardingView: View {
    @Environment(\.hPalette) private var palette
    @Environment(\.dismiss) private var dismiss
    @AppStorage("hasCompletedOnboarding") private var completed = false

    @State private var page = 0

    private struct Page: Identifiable {
        let id: Int
        let symbol: String
        let title: LocalizedStringKey
        let message: LocalizedStringKey
    }

    private let pages: [Page] = [
        Page(id: 0, symbol: "globe.asia.australia.fill",
             title: "Your whole day, one clock",
             message: "World clocks, focus sessions, and your meetings — together in one beautiful place."),
        Page(id: 1, symbol: "person.2.fill",
             title: "Keep every city in sight",
             message: "Add the places your teammates, clients, and family live. Day and night tinting shows who's awake at a glance."),
        Page(id: 2, symbol: "flame.fill",
             title: "Build a focus streak",
             message: "Finish one session a day and watch the heatmap fill up. Chimes and alarms arrive as notifications — allow them when asked."),
    ]

    var body: some View {
        VStack(spacing: Spacing.xxl) {
            #if os(iOS)
            TabView(selection: $page) {
                ForEach(pages) { pageView($0).tag($0.id) }
            }
            .tabViewStyle(.page)
            #else
            pageView(pages[page])
                .id(page)
                .transition(.opacity)
            pageDots
            #endif

            VStack(spacing: Spacing.sm) {
                if page < pages.count - 1 {
                    HButton("Continue") {
                        withAnimation(Motion.smooth()) { page += 1 }
                    }
                    HButton("Skip", kind: .quiet) { finish() }
                } else {
                    HButton("Get Started", systemImage: "arrow.right") { finish() }
                }
            }
            .padding(.horizontal, Spacing.xl3)
        }
        .padding(.vertical, Spacing.xl3)
        .background(palette.surfacePrimary)
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 520)
        #endif
        .interactiveDismissDisabled()
    }

    private var pageDots: some View {
        HStack(spacing: Spacing.sm) {
            ForEach(pages) { item in
                Circle()
                    .fill(item.id == page ? palette.accent : palette.surfaceTertiary)
                    .frame(width: Spacing.xs, height: Spacing.xs)
            }
        }
        .accessibilityHidden(true)
    }

    private func pageView(_ page: Page) -> some View {
        VStack(spacing: Spacing.xl) {
            Spacer()
            Image(systemName: page.symbol)
                .font(TypeScale.hero)
                .imageScale(.large)
                .foregroundStyle(palette.accent)
                .accessibilityHidden(true)
            Text(page.title)
                .font(TypeScale.largeTitle)
                .foregroundStyle(palette.textPrimary)
                .multilineTextAlignment(.center)
            Text(page.message)
                .font(TypeScale.body)
                .foregroundStyle(palette.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Spacing.xl)
            Spacer()
        }
    }

    private func finish() {
        completed = true
        dismiss()
    }
}

/// Attach to a root view: presents onboarding exactly once per install.
struct OnboardingGate: ViewModifier {
    @AppStorage("hasCompletedOnboarding") private var completed = false
    @State private var presented = false

    func body(content: Content) -> some View {
        content
            .onAppear { presented = !completed }
            .sheet(isPresented: $presented) { OnboardingView() }
    }
}

extension View {
    func onboardingGate() -> some View {
        modifier(OnboardingGate())
    }
}
