import SwiftUI
import SwiftData

@Model final class Habit {
    var title: String
    var completedDay: Date?
    init(title: String) { self.title = title }
    var completedToday: Bool { completedDay.map { Calendar.current.isDateInToday($0) } ?? false }
}
@Model final class Goal {
    var title: String
    var achieved: Bool = false
    init(title: String) { self.title = title }
}
@main struct AccomplivoApp: App {
    var body: some Scene {
        WindowGroup { RootView() }
            .modelContainer(for: [Habit.self, Goal.self])
    }
}
struct RootView: View {
    var body: some View {
        TabView {
            Tab("Today", systemImage: "sun.max") { TodayView() }
            Tab("Goals", systemImage: "target") { GoalsView() }
            Tab("Vision", systemImage: "photo.on.rectangle") { Placeholder(title: "Vision", icon: "photo.on.rectangle", detail: "Your future, in focus.") }
            Tab("Together", systemImage: "person.2") { Placeholder(title: "Together", icon: "person.2", detail: "Build better habits with friends. Coming soon.") }
            Tab("Profile", systemImage: "person.crop.circle") { Placeholder(title: "Profile", icon: "person.crop.circle", detail: "Your personal growth journey.") }
        }.tint(Color(red: 0.20, green: 0.40, blue: 0.30))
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
