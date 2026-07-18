import SwiftUI
import DesignSystem
import TimeKit

/// An offline equirectangular world map with a live day/night terminator and a
/// pin for every saved city — Horology's answer to Apple's world-clock map.
///
/// The projection is linear (`lon,lat → x,y`), so continents, the terminator
/// curve, and pins all place with the same simple math. Land geometry is the
/// bundled Natural Earth outline; the terminator uses `DayNight.subsolarPoint`.
struct WorldMapView: View {
    @Environment(\.hPalette) private var palette
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    let cities: [ResolvedCity]
    let now: Date

    /// A city already resolved to coordinates + zone by the parent (so the map
    /// never touches the city database itself).
    struct ResolvedCity: Identifiable {
        let id: String
        let name: String
        let latitude: Double
        let longitude: Double
        let timeZone: TimeZone
    }

    var body: some View {
        Color.clear
            .aspectRatio(2, contentMode: .fit)
            .overlay {
                GeometryReader { geo in
                    ZStack(alignment: .topLeading) {
                        Canvas { context, size in
                            drawLand(in: context, size: size)
                            drawNight(in: context, size: size)
                        }
                        ForEach(placedPins(in: geo.size)) { pin in
                            pinView(pin)
                        }
                    }
                }
            }
            .clipShape(.rect(cornerRadius: Radius.card))
            .overlay(
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                    .strokeBorder(palette.surfaceTertiary, lineWidth: 1)
            )
            .accessibilityLabel("World map showing \(cities.count) cities and the current day and night regions")
    }

    // MARK: Projection

    private func project(latitude: Double, longitude: Double, in size: CGSize) -> CGPoint {
        let x = (longitude + 180) / 360 * size.width
        let y = (90 - latitude) / 180 * size.height
        return CGPoint(x: x, y: y)
    }

    // MARK: Land

    private func drawLand(in context: GraphicsContext, size: CGSize) {
        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .color(palette.surfaceSecondary)
        )
        var land = Path()
        for ring in WorldLandmass.rings {
            guard let first = ring.points.first else { continue }
            land.move(to: project(latitude: first.y, longitude: first.x, in: size))
            for point in ring.points.dropFirst() {
                land.addLine(to: project(latitude: point.y, longitude: point.x, in: size))
            }
            land.closeSubpath()
        }
        context.fill(land, with: .color(palette.surfaceTertiary))
    }

    // MARK: Day / night terminator

    private func drawNight(in context: GraphicsContext, size: CGSize) {
        let sun = DayNight.subsolarPoint(at: now)
        let declination = sun.latitude * .pi / 180
        // Near an equinox the tangent blows up; a tiny floor keeps the curve
        // finite and the fill still resolves to the correct hemisphere.
        let tanDecl = max(abs(tan(declination)), 1e-6) * (declination < 0 ? -1 : 1)

        var terminator = Path()
        var first = true
        for lonStep in stride(from: -180.0, through: 180.0, by: 2.0) {
            let hourAngle = (lonStep - sun.longitude) * .pi / 180
            let lat = atan(-cos(hourAngle) / tanDecl) * 180 / .pi
            let point = project(latitude: lat, longitude: lonStep, in: size)
            if first {
                terminator.move(to: point)
                first = false
            } else {
                terminator.addLine(to: point)
            }
        }

        // Fill the winter hemisphere: south of the curve when the sun is north
        // of the equator, north of it otherwise.
        var night = terminator
        if sun.latitude >= 0 {
            night.addLine(to: CGPoint(x: size.width, y: size.height))
            night.addLine(to: CGPoint(x: 0, y: size.height))
        } else {
            night.addLine(to: CGPoint(x: size.width, y: 0))
            night.addLine(to: CGPoint(x: 0, y: 0))
        }
        night.closeSubpath()

        let veil = reduceTransparency ? 0.55 : 0.4
        context.fill(night, with: .color(.black.opacity(veil)))
        context.stroke(terminator, with: .color(palette.accent.opacity(0.7)), lineWidth: 1.5)
    }

    // MARK: Pins

    private struct PlacedPin: Identifiable {
        let id: String
        let name: String
        let timeZone: TimeZone
        let point: CGPoint
        let showLabel: Bool
    }

    /// Places a dot for every city, but suppresses labels that would collide
    /// with one already placed (e.g. Delhi + Meerut land on the same pixel).
    private func placedPins(in size: CGSize) -> [PlacedPin] {
        let dx = size.width * 0.08
        let dy = size.height * 0.07
        var labelAnchors: [CGPoint] = []
        return cities.map { city in
            let point = project(latitude: city.latitude, longitude: city.longitude, in: size)
            let collides = labelAnchors.contains { abs($0.x - point.x) < dx && abs($0.y - point.y) < dy }
            if !collides { labelAnchors.append(point) }
            return PlacedPin(
                id: city.id, name: city.name, timeZone: city.timeZone,
                point: point, showLabel: !collides
            )
        }
    }

    private func pinView(_ pin: PlacedPin) -> some View {
        ZStack {
            if pin.showLabel {
                label(for: pin)
                    .fixedSize()
                    .offset(y: -Spacing.lg)
            }
            Circle()
                .fill(palette.accent)
                .frame(width: Spacing.sm, height: Spacing.sm)
                .overlay(Circle().stroke(.black.opacity(0.4), lineWidth: 1))
        }
        .position(x: pin.point.x, y: pin.point.y)
        .allowsHitTesting(false)
    }

    private func label(for pin: PlacedPin) -> some View {
        VStack(spacing: Spacing.xxs) {
            Text(pin.name)
                .font(TypeScale.caption)
                .fontWeight(.semibold)
                .foregroundStyle(palette.textPrimary)
            Text(now, format: Date.FormatStyle(date: .none, time: .shortened, timeZone: pin.timeZone))
                .font(TypeScale.caption)
                .tickingDigits()
                .foregroundStyle(palette.textSecondary)
        }
        .padding(.horizontal, Spacing.xs)
        .padding(.vertical, Spacing.xxs)
        .background(
            RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
                .fill(.black.opacity(0.45))
        )
    }
}
