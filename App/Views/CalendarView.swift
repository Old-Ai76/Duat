import SwiftUI

struct CalendarView: View {
    @Environment(Clock.self) private var clock
    @AppStorage("dayOffset") private var offset = 0
    /// Months away from the current one.
    @State private var shown: KemeticDate?

    var body: some View {
        let today = KemeticDate(clock.today, offset: offset)
        let month = shown ?? KemeticDate(year: today.year, month: today.month, day: 1)
        let days = Array(1...KemeticDate.length(ofMonth: month.month, year: month.year))
        NavigationStack {
            Page {
                HStack {
                    arrow("chevron.left", "Previous month", month.previousMonth)
                    Spacer()
                    VStack(spacing: 2) {
                        Text(month.info.name).font(.system(.title, design: .serif).weight(.semibold)).multilineTextAlignment(.center)
                        Text("\(month.info.season), year \(String(month.year))").foregroundStyle(Theme.soft)
                    }
                    Spacer()
                    arrow("chevron.right", "Next month", month.nextMonth)
                }
                if month.month != today.month || month.year != today.year {
                    Button("Back to today") { shown = nil }.frame(maxWidth: .infinity)
                }
                ForEach([0, 10, 20], id: \.self) { start in
                    let week = days.filter { $0 > start && $0 <= start + 10 }
                    if !week.isEmpty {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 5), spacing: 8) {
                            ForEach(week, id: \.self) { day in
                                cell(KemeticDate(year: month.year, month: month.month, day: day), today: today)
                            }
                        }
                        .padding(.bottom, 4)
                    }
                }
                legend
                festivals(in: month)
            }
            .navigationDestination(for: CivilDay.self) { DayView(civil: $0) }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private func arrow(_ icon: String, _ label: String, _ target: (year: Int, month: Int)) -> some View {
        Button { shown = KemeticDate(year: target.year, month: target.month, day: 1) } label: {
            Image(systemName: icon).font(.title2).frame(width: 44, height: 44)
        }
        .accessibilityLabel(label)
    }

    private func cell(_ date: KemeticDate, today: KemeticDate) -> some View {
        let civil = date.civil(offset: offset)
        let isToday = date == today
        let feast = !Library.content.festivals(on: date).isEmpty
        let special = date.type != .ordinary && date.type != .extra
        return NavigationLink(value: civil) {
            VStack(spacing: 2) {
                Text("\(date.day)").font(.title3.weight(.semibold))
                Text(civil.short).font(.caption2).lineLimit(1).minimumScaleFactor(0.7).opacity(0.85)
                CeilingStar().fill(isToday ? Theme.night : Theme.gold).frame(width: 11, height: 11).opacity(feast ? 1 : 0)
            }
            .frame(maxWidth: .infinity, minHeight: 64)
            .foregroundStyle(isToday ? Theme.night : Theme.color(date.type))
            .background(isToday ? Theme.gold : Theme.panel, in: RoundedRectangle(cornerRadius: 10))
            .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(special ? Theme.color(date.type) : .clear, lineWidth: 1.5) }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(date.title), \(civil.short), \(Library.content.info(for: date.type).title)\(feast ? ", festival" : "")\(isToday ? ", today" : "")")
    }

    private var legend: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) { CeilingStar().fill(Theme.gold).frame(width: 14, height: 14); Text("Festival") }
            ForEach([DayType.ancestral, .holy, .rest], id: \.self) { type in
                HStack(spacing: 8) {
                    RoundedRectangle(cornerRadius: 3).strokeBorder(Theme.color(type), lineWidth: 1.5).frame(width: 14, height: 14)
                    Text(Library.content.info(for: type).title)
                }
            }
        }
        .font(.subheadline).foregroundStyle(Theme.soft)
    }

    @ViewBuilder private func festivals(in month: KemeticDate) -> some View {
        let list = Library.content.festivals.filter { $0.month == month.month }
        if !list.isEmpty {
            Panel {
                Text("Festivals this month").font(.title3.weight(.semibold))
                ForEach(list) { f in
                    NavigationLink(value: KemeticDate(year: month.year, month: f.month, day: f.startDay).civil(offset: offset)) {
                        HStack {
                            Text(f.name)
                            Spacer()
                            Text(f.span == 0 ? "\(f.startDay)" : "\(f.startDay) to \(f.endDay)").foregroundStyle(Theme.gold)
                        }
                        .padding(.vertical, 6)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

struct DayView: View {
    let civil: CivilDay
    @Environment(Store.self) private var store
    @AppStorage("dayOffset") private var offset = 0
    @State private var writing = false

    var body: some View {
        let date = KemeticDate(civil, offset: offset)
        let info = Library.content.info(for: date.type)
        let festivals = Library.content.festivals(on: date)
        Page {
            VStack(alignment: .leading, spacing: 4) {
                Text(date.title).font(.system(.largeTitle, design: .serif).weight(.semibold))
                Text(civil.long)
                Text("\(date.info.season), year \(String(date.year))").foregroundStyle(Theme.soft)
            }
            ForEach(festivals) { f in
                Panel {
                    Text(f.name).font(.title3.weight(.semibold))
                    Row("For", f.netjeru)
                    Row("What it is", f.what)
                    Row("What to do", f.how)
                    Spoken(f.say)
                    Text(f.source).font(.footnote).foregroundStyle(Theme.soft)
                }
            }
            if festivals.isEmpty || date.type != .ordinary {
                Panel {
                    Text(info.title).font(.title3.weight(.semibold)).foregroundStyle(Theme.color(date.type))
                    Text(info.what)
                    Row("What to do", info.how)
                    OriginTag(origin: info.origin)
                }
            }
            Panel {
                Text("Your notes").font(.title3.weight(.semibold))
                let entries = store.entries(on: civil)
                if entries.isEmpty { Text("Nothing written for this day yet.").foregroundStyle(Theme.soft) }
                ForEach(entries) { EntryRow(entry: $0) }
                Button("Add note") { writing = true }.buttonStyle(.bordered)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.night, for: .navigationBar)
        .sheet(isPresented: $writing) { NoteEditor(day: civil) }
    }
}
