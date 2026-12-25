import SwiftUI
import UniformTypeIdentifiers
import UserNotifications

struct SettingsView: View {
    @Environment(Store.self) private var store
    @Environment(Clock.self) private var clock
    @Environment(\.dismiss) private var dismiss
    @AppStorage("dayOffset") private var offset = 0
    @AppStorage("hiddenDeities") private var hidden = ""
    @AppStorage("reminderOn") private var reminderOn = false
    @AppStorage("reminderMinutes") private var minutes = 20 * 60
    @State private var message: String?
    @State private var importing = false
    @State private var exportURL: URL?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Daily offering reminder", isOn: Binding(get: { reminderOn }, set: { on in Task { await setReminder(on) } }))
                    if reminderOn {
                        DatePicker("Time", selection: time, displayedComponents: .hourAndMinute)
                    }
                } footer: { Text("Reminders may not work when Duat runs inside LiveContainer.") }

                Section("Daily rotation") {
                    ForEach(Library.content.deities + store.data.customDeities) { deity in
                        Toggle(deity.name, isOn: rotation(deity.id))
                    }
                }

                Section {
                    Stepper("Move by \(offset) days", value: $offset, in: -10...10)
                    LabeledContent("Today", value: KemeticDate(clock.today, offset: offset).title)
                } header: { Text("Calendar correction") } footer: {
                    Text("Leave this at 0 unless your other calendar shows a different day. A positive number starts the year later.")
                }

                Section {
                    if let exportURL { ShareLink("Export a backup", item: exportURL) }
                    Button("Import a backup") { importing = true }
                } header: { Text("Journal") } footer: {
                    Text("Your notes are only on this phone. Deleting the app deletes them, so export a backup now and then.")
                }

                Section("About") {
                    Text("Every text says whether it comes from ancient sources, modern practice, or was written for this app. Kemetic traditions differ, so follow your own community's teaching where it disagrees.")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .onAppear(perform: prepareExport)
            .fileImporter(isPresented: $importing, allowedContentTypes: [.json], onCompletion: importBackup)
            .alert("Duat", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
                Button("OK") { message = nil }
            } message: { Text(message ?? "") }
        }
        .preferredColorScheme(.dark)
    }

    private var time: Binding<Date> {
        Binding(
            get: { Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: Date()) ?? Date() },
            set: { new in
                let c = Calendar.current.dateComponents([.hour, .minute], from: new)
                minutes = (c.hour ?? 20) * 60 + (c.minute ?? 0)
                Task { await setReminder(true) }
            })
    }

    private func rotation(_ id: String) -> Binding<Bool> {
        Binding(
            get: { !hidden.split(separator: ",").contains { $0 == id } },
            set: { on in
                var ids = Set(hidden.split(separator: ",").map(String.init))
                if on { ids.remove(id) } else { ids.insert(id) }
                hidden = ids.sorted().joined(separator: ",")
            })
    }

    @MainActor private func setReminder(_ on: Bool) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["daily"])
        guard on else { reminderOn = false; return }
        do {
            guard try await center.requestAuthorization(options: [.alert, .sound]) else {
                reminderOn = false
                message = "Reminders are turned off for this app. You can allow them in the iPhone's Settings, under Notifications."
                return
            }
            let note = UNMutableNotificationContent()
            note.title = "A moment at your altar"
            note.body = "Today's offering is ready when you are."
            note.sound = .default
            let when = DateComponents(hour: minutes / 60, minute: minutes % 60)
            try await center.add(UNNotificationRequest(identifier: "daily", content: note, trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: true)))
            reminderOn = true
        } catch {
            reminderOn = false
            message = "Reminders aren't available here. If you're using LiveContainer, installing Duat directly with SideStore may help."
        }
    }

    private func prepareExport() {
        let url = FileManager.default.temporaryDirectory.appending(path: "duat-backup.json")
        do { try store.exportData().write(to: url, options: .atomic); exportURL = url }
        catch { message = "The backup couldn't be prepared." }
    }

    private func importBackup(_ result: Result<URL, Error>) {
        do {
            let url = try result.get()
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            let count = try store.importData(Data(contentsOf: url))
            prepareExport()
            message = count == 1 ? "1 entry was added." : "\(count) entries were added."
        } catch { message = "That file couldn't be imported. Your journal hasn't changed." }
    }
}
