import SwiftUI

struct JournalView: View {
    @Environment(Store.self) private var store
    @Environment(Clock.self) private var clock
    @AppStorage("dayOffset") private var offset = 0
    @State private var writing = false

    var body: some View {
        let entries = store.newestFirst
        let days = entries.map(\.day).reduce(into: [CivilDay]()) { if $0.last != $1 { $0.append($1) } }
        NavigationStack {
            Page {
                HStack {
                    Text("Journal").font(.system(.largeTitle, design: .serif).weight(.semibold))
                    Spacer()
                    Button { writing = true } label: { Image(systemName: "square.and.pencil").font(.title2).frame(width: 44, height: 44) }
                        .accessibilityLabel("Write a note")
                }
                if entries.isEmpty {
                    Panel {
                        Text("Nothing here yet").font(.title3.weight(.semibold))
                        Text("Offerings you mark as done and notes you write will appear here. They stay on this phone.")
                        Button("Write a note") { writing = true }.buttonStyle(.bordered)
                    }
                }
                ForEach(days, id: \.self) { day in
                    Panel {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(KemeticDate(day, offset: offset).title).font(.title3.weight(.semibold))
                            Text(day.long).font(.subheadline).foregroundStyle(Theme.soft)
                        }
                        ForEach(entries.filter { $0.day == day }) { EntryRow(entry: $0) }
                    }
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $writing) { NoteEditor(day: clock.today) }
        }
    }
}

struct EntryRow: View {
    let entry: JournalEntry
    @Environment(Store.self) private var store
    @State private var confirming = false

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: entry.kind == .offering ? "flame" : "pencil").foregroundStyle(Theme.gold).frame(width: 22)
            Text(entry.text).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
            Spacer()
            Button { confirming = true } label: { Image(systemName: "trash").foregroundStyle(Theme.soft).frame(width: 36, height: 36) }
                .accessibilityLabel("Delete entry")
        }
        .confirmationDialog("Delete this entry?", isPresented: $confirming, titleVisibility: .visible) {
            Button("Delete", role: .destructive) { store.delete(entry.id) }
        }
    }
}

struct NoteEditor: View {
    let day: CivilDay
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            TextEditor(text: $text)
                .focused($focused)
                .scrollContentBackground(.hidden)
                .padding()
                .background(Theme.night.ignoresSafeArea())
                .navigationTitle(day.short)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") {
                            store.add(JournalEntry(day: day, kind: .note, text: text.trimmed))
                            dismiss()
                        }
                        .disabled(text.trimmed.isEmpty)
                    }
                }
                .onAppear { focused = true }
        }
        .interactiveDismissDisabled(!text.trimmed.isEmpty)
        .preferredColorScheme(.dark)
    }
}
