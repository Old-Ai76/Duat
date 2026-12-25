import SwiftUI

@main
struct DuatApp: App {
    @State private var store = Store()
    @State private var clock = Clock()
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .environment(clock)
                .preferredColorScheme(.dark)
                .tint(Theme.gold)
                .onChange(of: phase) { _, new in if new == .active { clock.refresh() } }
                .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in
                    clock.refresh()
                }
        }
    }
}

/// Today's date, refreshed at midnight and whenever the app comes back.
@Observable
final class Clock {
    private(set) var today = CivilDay(Date())
    func refresh() {
        let now = CivilDay(Date())
        if now != today { today = now }
    }
}

enum Library {
    static let content: Content = {
        let url = Bundle.main.url(forResource: "content", withExtension: "json")!
        return try! JSONDecoder().decode(Content.self, from: Data(contentsOf: url))
    }()
}

struct RootView: View {
    @Environment(Store.self) private var store
    @State private var tab = UserDefaults.standard.string(forKey: "startTab") ?? "today"

    var body: some View {
        @Bindable var store = store
        TabView(selection: $tab) {
            TodayView().tabItem { Label("Today", systemImage: "sun.horizon") }.tag("today")
            CalendarView().tabItem { Label("Calendar", systemImage: "calendar") }.tag("calendar")
            AltarView().tabItem { Label("Altar", systemImage: "flame") }.tag("altar")
            HekaView().tabItem { Label("Heka", systemImage: "sparkles") }.tag("heka")
            JournalView().tabItem { Label("Journal", systemImage: "book.closed") }.tag("journal")
            #if DEBUG
            if tab == "motion" { MotionGallery().tag("motion") }
            #endif
        }
        .alert("Something went wrong", isPresented: Binding(get: { store.problem != nil }, set: { if !$0 { store.problem = nil } })) {
            Button("OK") { store.problem = nil }
        } message: { Text(store.problem ?? "") }
    }
}
