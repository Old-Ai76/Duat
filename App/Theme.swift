import SwiftUI

/// Colours follow the painted star ceilings of Egyptian tombs: deep blue, ochre stars.
enum Theme {
    static let night = Color(red: 0.055, green: 0.082, blue: 0.200)
    static let panel = Color(red: 0.098, green: 0.137, blue: 0.286)
    static let line = Color(red: 0.235, green: 0.290, blue: 0.470)
    static let gold = Color(red: 0.925, green: 0.722, blue: 0.330)
    static let faience = Color(red: 0.400, green: 0.780, blue: 0.720)
    static let carnelian = Color(red: 0.940, green: 0.520, blue: 0.420)
    static let text = Color(red: 0.960, green: 0.940, blue: 0.890)
    static let soft = Color(red: 0.720, green: 0.750, blue: 0.850)

    static func color(_ type: DayType) -> Color {
        switch type {
        case .ordinary, .extra: return text
        case .rest: return soft
        case .ancestral: return carnelian
        case .holy: return faience
        }
    }
}

/// The thin five-armed star painted on tomb ceilings.
struct CeilingStar: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let centre = CGPoint(x: rect.midX, y: rect.midY)
        let outer = min(rect.width, rect.height) / 2
        for i in 0..<10 {
            let angle: CGFloat = CGFloat(i) * .pi / 5 - .pi / 2
            let radius: CGFloat = i.isMultiple(of: 2) ? outer : outer * 0.24
            let point = CGPoint(x: centre.x + cos(angle) * radius, y: centre.y + sin(angle) * radius)
            if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.closeSubpath()
        return path
    }
}

struct Page<Inner: View>: View {
    var stars = false
    @ViewBuilder var content: Inner
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) { content }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
        }
        .background {
            ZStack {
                Theme.night
                if stars { NightSky() }
            }
            .ignoresSafeArea()
        }
        .foregroundStyle(Theme.text)
    }
}

struct Panel<Inner: View>: View {
    @ViewBuilder var content: Inner
    var body: some View {
        VStack(alignment: .leading, spacing: 14) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .background(Theme.panel, in: RoundedRectangle(cornerRadius: 16))
    }
}

struct Row: View {
    let label: String
    let text: String
    init(_ label: String, _ text: String) { self.label = label; self.text = text }
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.gold)
            Text(text).fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct Spoken: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text)
            .font(.system(.title3, design: .serif))
            .lineSpacing(5)
            .fixedSize(horizontal: false, vertical: true)
            .textSelection(.enabled)
            .padding(.leading, 14)
            .overlay(alignment: .leading) { Rectangle().fill(Theme.gold).frame(width: 2) }
    }
}

struct OriginTag: View {
    let origin: Origin
    var body: some View {
        Text(origin.label).font(.footnote).foregroundStyle(Theme.soft)
    }
}

extension CivilDay {
    var long: String {
        var style = Date.FormatStyle(date: .complete, time: .omitted)
        style.calendar = CivilDay.gregorian(.current)
        return date().formatted(style)
    }
    var short: String {
        var style = Date.FormatStyle().day().month(.abbreviated)
        style.calendar = CivilDay.gregorian(.current)
        return date().formatted(style)
    }
}

extension KemeticDate {
    var info: MonthInfo { Library.content.months[month - 1] }
    var title: String { "\(day) \(info.name)" }
}
