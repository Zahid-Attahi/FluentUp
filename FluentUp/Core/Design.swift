import SwiftUI

#if os(macOS)
private typealias PlatformColor = NSColor
#else
private typealias PlatformColor = UIColor
#endif

enum FluentLayout {
    static let contentWidth: CGFloat = 580
    static let pageInset: CGFloat = 20
    static let sectionSpacing: CGFloat = 24
    static let cardRadius: CGFloat = 24
    static let heroRadius: CGFloat = 30
}

extension Color {
    static let fluent = Color(light: PlatformColor(red: 0.34, green: 0.20, blue: 0.72, alpha: 1),
                              dark: PlatformColor(red: 0.77, green: 0.67, blue: 1, alpha: 1))
    static let canvas = Color(light: PlatformColor(red: 0.97, green: 0.96, blue: 0.99, alpha: 1),
                              dark: PlatformColor(red: 0.08, green: 0.07, blue: 0.12, alpha: 1))
    static let surface = Color(light: .white, dark: PlatformColor(red: 0.14, green: 0.13, blue: 0.19, alpha: 1))
    static let fluentMint = Color(light: PlatformColor(red: 0.06, green: 0.40, blue: 0.31, alpha: 1),
                                  dark: PlatformColor(red: 0.52, green: 0.88, blue: 0.73, alpha: 1))
    static let fluentCoral = Color(light: PlatformColor(red: 0.66, green: 0.24, blue: 0.28, alpha: 1),
                                   dark: PlatformColor(red: 1, green: 0.66, blue: 0.63, alpha: 1))
    static let fluentGold = Color(light: PlatformColor(red: 0.52, green: 0.32, blue: 0.05, alpha: 1),
                                  dark: PlatformColor(red: 1, green: 0.78, blue: 0.45, alpha: 1))
    static let heroInk = Color(red: 0.13, green: 0.09, blue: 0.25)
    static let heroOrchid = Color(red: 0.32, green: 0.20, blue: 0.63)
    static let actionOrchid = Color(red: 0.35, green: 0.22, blue: 0.73)

    private init(light: PlatformColor, dark: PlatformColor) {
        #if os(macOS)
        self.init(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
        })
        #else
        self.init(uiColor: UIColor { $0.userInterfaceStyle == .dark ? dark : light })
        #endif
    }
}

struct Page<Content: View>: View {
    var loadsLazily = false
    @ViewBuilder var content: Content

    var body: some View {
        ScrollView {
            Group {
                if loadsLazily {
                    LazyVStack(alignment: .leading, spacing: FluentLayout.sectionSpacing) { content }
                } else {
                    VStack(alignment: .leading, spacing: FluentLayout.sectionSpacing) { content }
                }
            }
            .frame(maxWidth: FluentLayout.contentWidth, alignment: .leading)
            .padding(.horizontal, FluentLayout.pageInset)
            .padding(.vertical, 18)
            .frame(maxWidth: .infinity)
        }
        .fluentScrollViewport()
        .background(Color.canvas)
        #if os(macOS)
        .accessibilityIdentifier("fluent-page")
        #endif
    }
}

struct Panel<Content: View>: View {
    var accent: Color? = nil
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) { content }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fluentSurface(accent: accent)
    }
}

extension View {
    @ViewBuilder func fluentRootNavigation() -> some View {
        #if os(iOS)
        self.toolbar(.hidden, for: .navigationBar)
        #else
        self
        #endif
    }

    @ViewBuilder func fluentInlineTitle() -> some View {
        #if os(iOS)
        self.navigationBarTitleDisplayMode(.inline)
        #else
        self
        #endif
    }

    @ViewBuilder func fluentLiteralInput() -> some View {
        #if os(iOS)
        self.textInputAutocapitalization(.never).autocorrectionDisabled()
        #else
        self.autocorrectionDisabled()
        #endif
    }

    func fluentScrollViewport() -> some View {
        self
            .scrollIndicators(.visible, axes: .vertical)
            .scrollDismissesKeyboard(.interactively)
            .contentMargins(.bottom, 12, for: .scrollContent)
    }

    func fluentSurface(radius: CGFloat = FluentLayout.cardRadius, accent: Color? = nil) -> some View {
        background {
            RoundedRectangle(cornerRadius: radius)
                .fill(Color.surface)
                .overlay { RoundedRectangle(cornerRadius: radius).fill((accent ?? .clear).opacity(0.06)) }
                .overlay { RoundedRectangle(cornerRadius: radius).strokeBorder(.primary.opacity(0.10)) }
                .shadow(color: .black.opacity(0.045), radius: 10, y: 4)
        }
    }
}

struct PageHeading: View {
    let title: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.largeTitle.weight(.bold)).fontDesign(.rounded)
                .accessibilityAddTraits(.isHeader)
            Text(detail).font(.subheadline).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct SymbolBadge: View {
    let symbol: String
    var tint = Color.fluent
    var size: CGFloat = 46

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.39, weight: .semibold))
            .foregroundStyle(tint)
            .frame(width: size, height: size)
            .background(tint.opacity(0.13), in: RoundedRectangle(cornerRadius: size * 0.34))
            .accessibilityHidden(true)
    }
}

struct HeroSurface<Content: View>: View {
    let symbol: String
    var accent = Color(red: 0.76, green: 0.66, blue: 1)
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(21)
            .foregroundStyle(.white)
            .background {
                RoundedRectangle(cornerRadius: FluentLayout.heroRadius)
                    .fill(LinearGradient(colors: [.heroInk, .heroOrchid, .heroInk],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                    .overlay {
                        RoundedRectangle(cornerRadius: FluentLayout.heroRadius)
                            .strokeBorder(.white.opacity(0.17))
                    }
                    .overlay(alignment: .trailing) {
                        if !symbol.isEmpty {
                            OrbitArtwork(symbol: symbol, accent: accent)
                                .frame(width: 150)
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: FluentLayout.heroRadius))
                    .shadow(color: Color.heroInk.opacity(0.19), radius: 14, y: 7)
                    .allowsHitTesting(false)
            }
    }
}

private struct OrbitArtwork: View {
    let symbol: String
    let accent: Color

    var body: some View {
        GeometryReader { geometry in
            let center = CGPoint(x: geometry.size.width * 0.80, y: geometry.size.height * 0.52)
            Canvas { context, _ in
                for offset in [25.0, 51, 77, 103] {
                    let rect = CGRect(x: center.x - offset, y: center.y - offset, width: offset * 2, height: offset * 2)
                    context.stroke(Path(ellipseIn: rect), with: .color(accent.opacity(0.20)), lineWidth: 1)
                }
                for point in [CGPoint(x: center.x - 69, y: center.y + 34), CGPoint(x: center.x - 33, y: center.y - 60)] {
                    context.fill(Path(ellipseIn: CGRect(x: point.x, y: point.y, width: 6, height: 6)),
                                 with: .color(accent.opacity(0.72)))
                }
            }
            Image(systemName: symbol)
                .font(.system(size: 32, weight: .medium))
                .foregroundStyle(accent.opacity(0.78))
                .rotationEffect(.degrees(-14))
                .position(center)
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

struct BrandMark: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24)
                .fill(LinearGradient(colors: [.actionOrchid, .heroInk], startPoint: .topTrailing, endPoint: .bottomLeading))
            GeometryReader { geometry in
                Image(systemName: "bubble.left.and.bubble.right.fill")
                    .font(.system(size: geometry.size.width * 0.39, weight: .medium))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

struct PressFeedback: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.975 : 1)
            .opacity(enabled ? (configuration.isPressed ? 0.84 : 1) : 0.48)
            .animation(reduceMotion ? nil : .snappy(duration: 0.19), value: configuration.isPressed)
    }
}

struct PrimaryButton: View {
    var title: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title).font(.headline)
                .frame(maxWidth: .infinity, minHeight: 50)
                .padding(.horizontal, 12)
                .foregroundStyle(.white)
                .background {
                    RoundedRectangle(cornerRadius: 17)
                        .fill(LinearGradient(colors: [.actionOrchid, .heroOrchid],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                }
        }
        .buttonStyle(PressFeedback())
    }
}

struct FeatureTile: View {
    let title: String
    let detail: String
    let symbol: String
    var tint = Color.fluent

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                SymbolBadge(symbol: symbol, tint: tint, size: 42)
                Spacer(minLength: 0)
                Image(systemName: "arrow.up.right").font(.caption.weight(.semibold)).foregroundStyle(tint)
                    .accessibilityHidden(true)
            }
            Text(title).font(.headline).foregroundStyle(.primary)
            Text(detail).font(.subheadline).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 106, alignment: .topLeading)
        .padding(14)
        .fluentSurface(accent: tint)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

struct SectionTitle: View {
    let title: String
    init(_ title: String) { self.title = title }

    var body: some View {
        Text(title).font(.title2.weight(.heavy)).fontDesign(.rounded).accessibilityAddTraits(.isHeader)
    }
}

struct MetricTile: View {
    let value: Int
    let label: String
    let symbol: String
    var tint = Color.fluent

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            SymbolBadge(symbol: symbol, tint: tint, size: 33)
            Text(value, format: .number).font(.title2.weight(.heavy)).fontDesign(.rounded).monospacedDigit()
            Text(label).font(.caption.weight(.medium)).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .fluentSurface(radius: 19, accent: tint)
        .accessibilityElement(children: .combine)
    }
}

struct ProgressTrack: View {
    let fraction: Double
    var tint = Color.fluent
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(tint.opacity(0.16))
                Capsule().fill(tint)
                    .frame(width: geometry.size.width * min(max(fraction, 0), 1))
            }
        }
        .frame(height: 8)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: fraction)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

struct WeekActivity: View {
    let dates: [Date]
    let today: Date
    let calendar: Calendar

    var body: some View {
        let start = calendar.dateInterval(of: .weekOfYear, for: today)?.start ?? calendar.startOfDay(for: today)
        let days = (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
        let counts = days.map { day in dates.filter { calendar.isDate($0, inSameDayAs: day) }.count }
        let total = counts.reduce(0, +)
        let peak = max(1, counts.max() ?? 0)
        Panel {
            SectionTitle("This week")
            Text(total == 1 ? "1 lesson completion" : "\(total) lesson completions").font(.subheadline).foregroundStyle(.secondary)
            HStack(alignment: .bottom, spacing: 7) {
                ForEach(Array(days.enumerated()), id: \.element) { index, day in
                    let count = counts[index]
                    let isToday = calendar.isDate(day, inSameDayAs: today)
                    VStack(spacing: 8) {
                        ZStack(alignment: .bottom) {
                            Capsule().fill(Color.fluent.opacity(0.09)).frame(width: 15, height: 40)
                            Capsule().fill(Color.fluent.opacity(count == 0 ? 0.14 : 0.9))
                                .frame(width: 15, height: count == 0 ? 5 : 10 + 30 * Double(count) / Double(peak))
                        }
                        Text(day.formatted(.dateTime.weekday(.narrow)))
                            .font(.caption.weight(isToday ? .bold : .medium))
                            .foregroundStyle(isToday ? Color.fluent : .secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(day.formatted(.dateTime.weekday(.wide)))
                    .accessibilityValue(count == 1 ? "1 completed lesson" : "\(count) completed lessons")
                }
            }
            .padding(.top, 3)
        }
    }
}

// FluentUp's speech-bubble companion is drawn with device-native vector paths.
struct FluentCompanion: View {
    var celebrate = false

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width, size.height) / 100
            let origin = CGPoint(x: (size.width - 100 * scale) / 2, y: (size.height - 100 * scale) / 2)
            let transform = CGAffineTransform(a: scale, b: 0, c: 0, d: scale, tx: origin.x, ty: origin.y)
            let mint = Color(red: 0.68, green: 0.93, blue: 0.81)
            let orchid = Color(red: 0.77, green: 0.65, blue: 1)
            let gold = Color(red: 1, green: 0.79, blue: 0.45)

            func fill(_ path: Path, _ color: Color) {
                context.fill(path.applying(transform), with: .color(color))
            }
            func dot(_ x: CGFloat, _ y: CGFloat, _ diameter: CGFloat, _ color: Color) {
                fill(Path(ellipseIn: CGRect(x: x, y: y, width: diameter, height: diameter)), color)
            }

            fill(Path(ellipseIn: CGRect(x: 6, y: 7, width: 88, height: 88)), orchid.opacity(0.19))
            let wing = Path { path in
                path.move(to: CGPoint(x: 20, y: 54))
                path.addQuadCurve(to: CGPoint(x: 5, y: 40), control: CGPoint(x: 9, y: 53))
                path.addQuadCurve(to: CGPoint(x: 27, y: 44), control: CGPoint(x: 20, y: 36))
                path.closeSubpath()
            }
            fill(wing, gold)
            let bubble = Path { path in
                path.addRoundedRect(in: CGRect(x: 23, y: 23, width: 54, height: 50),
                                    cornerSize: CGSize(width: 20, height: 20))
                path.move(to: CGPoint(x: 35, y: 68))
                path.addQuadCurve(to: CGPoint(x: 30, y: 83), control: CGPoint(x: 32, y: 78))
                path.addQuadCurve(to: CGPoint(x: 53, y: 69), control: CGPoint(x: 42, y: 79))
                path.closeSubpath()
            }
            fill(bubble, mint)
            let headset = Path { path in
                path.move(to: CGPoint(x: 30, y: 38))
                path.addQuadCurve(to: CGPoint(x: 69, y: 37), control: CGPoint(x: 48, y: 11))
            }
            context.stroke(headset.applying(transform), with: .color(Color.heroOrchid), lineWidth: 3 * scale)
            for x in [25.0, 69.0] {
                fill(Path(roundedRect: CGRect(x: x, y: 34, width: 7, height: 15), cornerRadius: 3), orchid)
            }
            dot(38, 46, 5, .heroInk)
            dot(57, 46, 5, .heroInk)
            let smile = Path { path in
                path.move(to: CGPoint(x: 45, y: 55))
                path.addQuadCurve(to: CGPoint(x: 56, y: 55), control: CGPoint(x: 50, y: 64))
            }
            context.stroke(smile.applying(transform), with: .color(Color.heroInk), lineWidth: 2 * scale)
            dot(33, 55, 6, gold)
            dot(61, 55, 6, gold)
            dot(81, 23, 5, gold)
            dot(78, 69, 4, mint)
            if celebrate {
                dot(10, 21, 6, mint)
                dot(84, 56, 5, gold)
                dot(67, 84, 5, orchid)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

struct DailyGoalRing: View {
    let fraction: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var displayed = 0.0

    var body: some View {
        ZStack {
            Circle().stroke(Color.fluentMint.opacity(0.16), lineWidth: 7)
            Circle().trim(from: 0, to: displayed)
                .stroke(Color.fluentMint.gradient, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                .rotationEffect(.degrees(-90))
            if fraction >= 1 {
                Image(systemName: "checkmark").font(.title3.weight(.heavy))
            } else {
                Text(fraction.formatted(.percent.precision(.fractionLength(0))))
                    .font(.subheadline.weight(.heavy)).monospacedDigit()
            }
        }
        .foregroundStyle(Color.fluentMint)
        .frame(width: 64, height: 64)
        .padding(4)
        .onChange(of: fraction, initial: true) { _, progress in
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.55)) { displayed = progress }
        }
        .accessibilityHidden(true)
    }
}
