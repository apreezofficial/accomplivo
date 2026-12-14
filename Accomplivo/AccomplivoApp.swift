import SwiftUI
import SwiftData
import GoogleSignIn

@Model final class Habit {
    var title: String
    var completedDay: Date?          // legacy single-day field, merged into `completions`
    var completions: [Date] = []     // one entry per completed day (start of day)
    init(title: String) { self.title = title }
    var history: [Date] { completions + (completedDay.map { [$0] } ?? []) }
    var completedToday: Bool { HabitStats.isDone(history, on: .now) }
    var streak: Int { HabitStats.currentStreak(history) }
    var longestStreak: Int { HabitStats.longestStreak(history) }
    func toggleToday() {
        completions = HabitStats.toggled(history, on: .now)
        completedDay = nil
    }
}
struct GoalNote: Codable, Hashable, Identifiable {
    var id = UUID()
    var text: String
    var date: Date = .now
}
@Model final class Goal {
    var title: String
    var achieved: Bool = false
    var category: String = "Other"
    var why: String = ""
    var deadline: Date?
    var themeIndex: Int = 0
    @Attribute(.externalStorage) var imageData: Data?
    var notes: [GoalNote] = []
    init(title: String) { self.title = title }
}
@main struct AccomplivoApp: App {
    @UIApplicationDelegateAdaptor(PushDelegate.self) var pushDelegate
    var body: some Scene {
        WindowGroup { RootView().preferredColorScheme(.dark).scrollDismissesKeyboard(.interactively).onAppear { KeyboardDone.install() }.onOpenURL { url in _ = GIDSignIn.sharedInstance.handle(url) } }
            .modelContainer(for: [Habit.self, Goal.self, VisionItem.self, Partner.self])
    }
}
struct RootView: View {
    var body: some View {
        TabView {
            Tab("Today", systemImage: "sun.max") { TodayView() }
            Tab("Goals", systemImage: "target") { GoalsView() }
            Tab("Vision", systemImage: "photo.on.rectangle") { VisionView() }
            Tab("Together", systemImage: "person.2") { TogetherView() }
            Tab("Profile", systemImage: "person.crop.circle") { ProfileView() }
        }.tint(Color(red: 0.49, green: 0.29, blue: 0.98))
    }
}
struct Placeholder: View {
    let title: String
    let icon: String
    let detail: String
    var body: some View {
        NavigationStack {
            ContentUnavailableView(title, systemImage: icon, description: Text(detail))
                .navigationTitle(title)
        }
    }
}
