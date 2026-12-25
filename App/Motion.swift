import SwiftUI

/// Faint stars that brighten and dim slowly. Still when Reduce Motion is on.
struct NightSky: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @Environment(\.scenePhase) private var phase

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 12.0, paused: still || phase != .active)) { context in
            let time = still ? 0 : context.date.timeIntervalSinceReferenceDate
            Canvas { canvas, size in
                for i in 0..<46 {
                    let x = Self.scatter(i, 12.9898) * size.width
                    let y = Self.scatter(i, 78.233) * size.height
                    let width = 5 + Self.scatter(i, 37.719) * 9
                    let speed = 0.35 + Self.scatter(i, 4.581) * 0.6
                    let phase: Double = time * speed + Double(i) * 1.7
                    let wave: Double = (sin(phase) + 1) / 2
                    let box = CGRect(x: x, y: y, width: width, height: width)
                    canvas.fill(CeilingStar().path(in: box), with: .color(Theme.gold.opacity(0.08 + 0.26 * wave)))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// The same scattered positions every time, 0..<1.
    private static func scatter(_ i: Int, _ seed: Double) -> Double {
        let value: Double = sin(Double(i + 1) * seed) * 43758.5453
        return value - value.rounded(.down)
    }
}

/// The day in Egyptian numerals: an arch for ten, a stroke for one.
struct DayNumeral: View {
    let day: Int
    var body: some View {
        HStack(spacing: 7) {
            ForEach(0..<(day / 10), id: \.self) { _ in
                Arch().stroke(Theme.gold, style: StrokeStyle(lineWidth: 4, lineCap: .round)).frame(width: 24, height: 30)
            }
            ForEach(0..<(day % 10), id: \.self) { _ in
                Capsule().fill(Theme.gold).frame(width: 4, height: 30)
            }
        }
        .accessibilityHidden(true)
    }
}

private struct Arch: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let radius = rect.width / 2
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + radius))
        path.addArc(center: CGPoint(x: rect.midX, y: rect.minY + radius), radius: radius,
                    startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        return path
    }
}

/// A clay oil lamp that lights when the day's offering is done.
struct OilLamp: View {
    let lit: Bool
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack {
                Circle()
                    .fill(RadialGradient(colors: [Theme.gold.opacity(0.45), .clear], center: .center, startRadius: 0, endRadius: w * 0.55))
                    .frame(width: w * 1.1, height: w * 1.1)
                    .position(x: w / 2, y: h * 0.4)
                    .opacity(lit ? 1 : 0)
                TimelineView(.animation(minimumInterval: 1.0 / 20.0, paused: still || !lit)) { context in
                    let t = still ? 0 : context.date.timeIntervalSinceReferenceDate
                    let sway: Double = sin(t * 5.1) * 0.6 + sin(t * 8.3) * 0.4
                    ZStack(alignment: .bottom) {
                        Flame().fill(Theme.gold)
                        Flame().fill(Theme.text).frame(width: w * 0.11, height: h * 0.26)
                    }
                    .frame(width: w * 0.24, height: h * 0.52)
                    .scaleEffect(x: 1, y: 1 + sway * 0.05, anchor: .bottom)
                    .rotationEffect(.degrees(sway * 2.5), anchor: .bottom)
                }
                .frame(width: w * 0.24, height: h * 0.52)
                .scaleEffect(lit ? 1 : 0.01, anchor: .bottom)
                .opacity(lit ? 1 : 0)
                .position(x: w / 2, y: h * 0.40)
                Bowl().fill(lit ? Theme.carnelian : Theme.line)
                    .frame(width: w * 0.8, height: h * 0.28)
                    .position(x: w / 2, y: h * 0.80)
            }
            .animation(still ? nil : .spring(duration: 0.7, bounce: 0.35), value: lit)
        }
        .accessibilityHidden(true)
    }
}

private struct Flame: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.midX, y: r.minY))
        p.addCurve(to: CGPoint(x: r.midX, y: r.maxY),
                   control1: CGPoint(x: r.maxX + r.width * 0.1, y: r.minY + r.height * 0.45),
                   control2: CGPoint(x: r.maxX + r.width * 0.1, y: r.maxY))
        p.addCurve(to: CGPoint(x: r.midX, y: r.minY),
                   control1: CGPoint(x: r.minX - r.width * 0.1, y: r.maxY),
                   control2: CGPoint(x: r.minX - r.width * 0.1, y: r.minY + r.height * 0.45))
        return p
    }
}

private struct Bowl: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        p.addCurve(to: CGPoint(x: r.minX, y: r.minY),
                   control1: CGPoint(x: r.maxX - r.width * 0.12, y: r.maxY + r.height * 0.32),
                   control2: CGPoint(x: r.minX + r.width * 0.12, y: r.maxY + r.height * 0.32))
        return p
    }
}

/// Grain that grows a little each day of the Mysteries of Wesir.
struct GrainPanel: View {
    let day: Int
    let growth: Double
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var shown = 0.0

    var body: some View {
        HStack(spacing: 16) {
            TimelineView(.animation(minimumInterval: 1.0 / 20.0, paused: still)) { context in
                let t = still ? 0 : context.date.timeIntervalSinceReferenceDate
                Grain(growth: shown, sway: sin(t * 1.1))
            }
            .frame(width: 104, height: 112)
            VStack(alignment: .leading, spacing: 3) {
                Text("Day \(day - 11) of 19").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.faience)
                Text(stage).fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
        .onAppear { grow(to: growth) }
        .onChange(of: growth) { _, new in grow(to: new) }
    }

    private func grow(to value: Double) {
        withAnimation(still ? nil : .easeOut(duration: 1.6)) { shown = value }
    }

    private var stage: String {
        switch growth {
        case ..<0.15: return "The grain is in the earth."
        case ..<0.4: return "The first shoots are up."
        case ..<0.7: return "The grain is growing."
        case ..<0.99: return "The grain stands tall."
        default: return "The grain is full. The djed is raised."
        }
    }
}

struct Grain: View, Animatable {
    var growth: Double
    var sway: Double

    var animatableData: Double {
        get { growth }
        set { growth = newValue }
    }

    var body: some View {
        Canvas { canvas, size in
            drawStem(0, x: 0.34, scale: 0.80, in: &canvas, size: size)
            drawStem(1, x: 0.50, scale: 1.00, in: &canvas, size: size)
            drawStem(2, x: 0.66, scale: 0.72, in: &canvas, size: size)
            let tray = CGRect(x: size.width * 0.12, y: size.height * 0.80, width: size.width * 0.76, height: size.height * 0.17)
            canvas.fill(Bowl().path(in: tray), with: .color(Theme.carnelian))
        }
    }

    private func drawStem(_ index: Int, x: CGFloat, scale: CGFloat, in canvas: inout GraphicsContext, size: CGSize) {
        let grown = CGFloat(growth)
        let soil: CGFloat = size.height * 0.80
        let height: CGFloat = soil * 0.92 * scale * grown
        let lean: CGFloat = CGFloat(index - 1) * 7 + CGFloat(sway) * 2.5
        let base = CGPoint(x: size.width * x, y: soil + 2)
        let tip = CGPoint(x: base.x + lean * grown, y: soil - height)
        let bend = CGPoint(x: base.x, y: soil - height * 0.55)

        var line = Path()
        line.move(to: base)
        line.addQuadCurve(to: tip, control: bend)
        canvas.stroke(line, with: .color(Theme.faience), style: StrokeStyle(lineWidth: 3, lineCap: .round))

        let leafStarts: [Double] = [0.18, 0.42, 0.66]
        for n in 0..<leafStarts.count {
            let at = leafStarts[n]
            guard growth > at else { continue }
            let open = CGFloat(min(1.0, (growth - at) / 0.2))
            let root = Self.point(CGFloat(at * 0.95 / growth), base, bend, tip)
            let side: CGFloat = (n + index) % 2 == 0 ? 1 : -1
            canvas.fill(Self.leaf(from: root, side: side, open: open), with: .color(Theme.faience))
        }

        guard growth > 0.8 else { return }
        let ripe = CGFloat(min(1.0, (growth - 0.8) / 0.2))
        for k in 0..<4 {
            let y: CGFloat = tip.y - 5 + CGFloat(k) * 5 * ripe
            drawKernel(x: tip.x - 5.8 * ripe, y: y, ripe: ripe, in: &canvas)
            drawKernel(x: tip.x + 0.6 * ripe, y: y, ripe: ripe, in: &canvas)
        }
    }

    private func drawKernel(x: CGFloat, y: CGFloat, ripe: CGFloat, in canvas: inout GraphicsContext) {
        let box = CGRect(x: x, y: y, width: 5.2 * ripe, height: 7.5 * ripe)
        canvas.fill(Path(ellipseIn: box), with: .color(Theme.gold))
    }

    /// A point along the curved stem, 0 at the soil and 1 at the tip.
    private static func point(_ f: CGFloat, _ a: CGPoint, _ b: CGPoint, _ c: CGPoint) -> CGPoint {
        let u: CGFloat = 1 - f
        let wa: CGFloat = u * u
        let wb: CGFloat = 2 * u * f
        let wc: CGFloat = f * f
        return CGPoint(x: wa * a.x + wb * b.x + wc * c.x, y: wa * a.y + wb * b.y + wc * c.y)
    }

    private static func leaf(from root: CGPoint, side: CGFloat, open: CGFloat) -> Path {
        let reach: CGFloat = side * open
        let end = CGPoint(x: root.x + 17 * reach, y: root.y - 12 * open)
        let upper = CGPoint(x: root.x + 4 * reach, y: root.y - 13 * open)
        let lower = CGPoint(x: root.x + 13 * reach, y: root.y - 1)
        var path = Path()
        path.move(to: root)
        path.addQuadCurve(to: end, control: upper)
        path.addQuadCurve(to: root, control: lower)
        return path
    }
}

#if DEBUG
/// Every state at once, for checking pictures in the simulator.
struct MotionGallery: View {
    var body: some View {
        Page(stars: true) {
            HStack { ForEach([10, 23, 29], id: \.self) { DayNumeral(day: $0).scaleEffect(0.6) } }
            HStack(spacing: 40) {
                OilLamp(lit: false).frame(width: 64, height: 60)
                OilLamp(lit: true).frame(width: 64, height: 60)
                OilLamp(lit: true).frame(width: 128, height: 120)
            }
            ForEach([12, 16, 21, 26, 30], id: \.self) { day in
                GrainPanel(day: day, growth: Double(day - 11) / 19)
            }
        }
    }
}
#endif
