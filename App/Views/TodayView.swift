import SwiftUI

struct TodayView: View {
    @Environment(Clock.self) private var clock
    @Environment(Store.self) private var store
    @AppStorage("dayOffset") private var offset = 0
    @AppStorage("hiddenDeities") private var hidden = ""
    @State private var showSettings = false
    @State private var writing = false

    var body: some View {
        let date = KemeticDate(clock.today, offset: offset)
        NavigationStack {
            Page(stars: true) {
                header(date)
                NavigationLink { DayView(civil: clock.today) } label: { daySummary(date) }
                    .buttonStyle(.plain)
                altarCard
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showSettings = true } label: { Image(systemName: "gearshape") }
                        .accessibilityLabel("Settings")
                }
            }
            .toolbarBackground(Theme.night, for: .navigationBar)
            .sheet(isPresented: $showSettings) { SettingsView() }
            .sheet(isPresented: $writing) { NoteEditor(day: clock.today) }
        }
    }

    private func header(_ date: KemeticDate) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            DayNumeral(day: date.day).padding(.bottom, 6)
            Text(date.title)
                .font(.system(size: 46, weight: .semibold, design: .serif))
                .minimumScaleFactor(0.5)
                .lineLimit(2)
            Text(clock.today.long).font(.title3)
            Text("\(date.info.season), year \(String(date.year))").foregroundStyle(Theme.soft)
            if !date.isExtraDay { WeekStrip(date: date).padding(.top, 12) }
        }
    }

    private func daySummary(_ date: KemeticDate) -> some View {
        let festival = Library.content.festivals(on: date).first
        let info = Library.content.info(for: date.type)
        return Panel {
            HStack(alignment: .top) {
                Text(festival?.name ?? info.title).font(.title3.weight(.semibold))
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(Theme.soft)
            }
            if festival != nil, date.type != .ordinary, date.type != .extra {
                Text("Also: \(info.title)").foregroundStyle(Theme.color(date.type))
            }
            Text(festival?.what ?? info.what).fixedSize(horizontal: false, vertical: true)
            Row("What to do", festival?.how ?? info.how)
            if let growth = date.grainGrowth { GrainPanel(day: date.day, growth: growth) }
        }
        .multilineTextAlignment(.leading)
    }

    @ViewBuilder private var altarCard: some View {
        let off = Set(hidden.split(separator: ",").map(String.init))
        let altar = (Library.content.deities + store.data.customDeities).filter { !off.contains($0.id) }
        if let pick = suggestion(for: clock.today, altar: altar) {
            let done = store.hasOffering(on: clock.today, to: pick.deity.id)
            Panel {
                HStack {
                    Text("At your altar: \(pick.deity.name)").font(.title3.weight(.semibold))
                    Spacer()
                    OilLamp(lit: done).frame(width: 64, height: 60)
                }
                Row("Offer", pick.offering.offer)
                if !pick.offering.why.isEmpty { Row("Why", pick.offering.why) }
                if !pick.offering.how.isEmpty { Row("How", pick.offering.how) }
                if !pick.offering.say.isEmpty { Spoken(pick.offering.say) }
                OriginTag(origin: pick.offering.origin)
                HStack {
                    Button {
                        if done { store.removeOffering(on: clock.today, to: pick.deity.id) }
                        else { store.add(JournalEntry(day: clock.today, kind: .offering, deity: pick.deity.id, text: "\(pick.deity.name): \(pick.offering.offer)")) }
                    } label: {
                        Label(done ? "Done" : "Mark as done", systemImage: done ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(Theme.night)
                    }
                    .buttonStyle(.borderedProminent)
                    Button("Add note") { writing = true }.buttonStyle(.bordered)
                }
            }
            .sensoryFeedback(trigger: done) { _, now in now ? .success : nil }
        } else {
            Panel {
                Text("No one is in your daily rotation").font(.title3.weight(.semibold))
                Text("Turn on at least one of your Netjeru in Settings to get a daily offering.")
                Button("Open Settings") { showSettings = true }.buttonStyle(.bordered)
            }
        }
    }
}

/// The ten-day week as ten ceiling stars, with today lit.
struct WeekStrip: View {
    let date: KemeticDate
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 0) {
                ForEach(1...10, id: \.self) { n in
                    let type = KemeticDate(year: date.year, month: 1, day: n).type
                    CeilingStar()
                        .fill(n == date.dayOfWeek ? Theme.gold : Theme.color(type).opacity(n < date.dayOfWeek ? 0.35 : 0.75))
                        .frame(width: n == date.dayOfWeek ? 32 : 18, height: 32)
                        .frame(maxWidth: .infinity)
                }
            }
            Text("Day \(date.dayOfWeek) of the ten-day week").font(.subheadline).foregroundStyle(Theme.soft)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Day \(date.dayOfWeek) of the ten-day week")
    }
}
