import SwiftUI
import SwiftData

let goalCategories = ["Business", "Career", "Creative", "Emotional", "Environmental", "Experience", "Family", "Financial", "Health", "Intellectual", "Me", "Other", "Relationships", "School", "Social", "Spiritual"]
let goalThemes: [[Color]] = [[.purple, .indigo], [.teal, .blue], [.orange, .red], [.pink, .purple], [.green, .teal], [.yellow, .orange], [.indigo, .black], [.mint, .cyan]]

struct GoalsView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Goal.title) private var goals: [Goal]
    @State private var adding = false
    @State private var filter = "All"
    private var filters: [String] { ["All"] + Array(Set(goals.map(\.category))).sorted() }
    private var shown: [Goal] { filter == "All" ? goals : goals.filter { $0.category == filter } }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 18) {
                            ForEach(filters, id: \.self) { f in
                                Button(f) { filter = f }.font(.headline).foregroundStyle(filter == f ? Color.primary : Color.secondary)
                            }
                        }
                    }
                    if goals.isEmpty { ContentUnavailableView("Dream bigger", systemImage: "target", description: Text("Tap + to set your first goal.")) }
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        ForEach(shown) { goal in
                            NavigationLink { GoalDetailView(goal: goal) } label: { GoalCard(goal: goal) }.buttonStyle(.plain)
                        }
                    }
                }.padding()
            }
            .navigationTitle("My goals")
            .toolbar { Button("Add goal", systemImage: "plus") { adding = true } }
            .fullScreenCover(isPresented: $adding) { NewGoalFlow() }
        }
    }
}

struct GoalCard: View {
    let goal: Goal
    var body: some View {
        ZStack {
            LinearGradient(colors: goalThemes[goal.themeIndex % goalThemes.count], startPoint: .topLeading, endPoint: .bottomTrailing)
            Text(goal.title).font(.subheadline.bold()).multilineTextAlignment(.center).padding(8).foregroundStyle(.white)
            if goal.achieved { Image(systemName: "checkmark.circle.fill").font(.title).foregroundStyle(.white).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing).padding(8) }
        }.frame(height: 110).clipShape(RoundedRectangle(cornerRadius: 14)).opacity(goal.achieved ? 0.7 : 1)
    }
}

struct GoalDetailView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Bindable var goal: Goal
    var body: some View {
        Form {
            Section { Text(goal.title).font(.title2.bold()); Text(goal.category).foregroundStyle(.secondary) }
            if !goal.why.isEmpty { Section("Why it matters") { Text(goal.why) } }
            if let d = goal.deadline { Section("Target date") { Text(d.formatted(date: .long, time: .omitted)) } }
            Section { Toggle("Achieved", isOn: $goal.achieved) }
            Section { Button("Delete goal", role: .destructive) { context.delete(goal); dismiss() } }
        }.navigationBarTitleDisplayMode(.inline)
    }
}

struct NewGoalFlow: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var step = 0
    @State private var title = ""
    @State private var theme = 0
    @State private var category = "Business"
    @State private var why = ""
    @State private var hasDeadline = false
    @State private var deadline = Calendar.current.date(byAdding: .month, value: 3, to: .now) ?? .now
    @FocusState private var focused: Bool
    private let steps = 4
    private var canNext: Bool { step != 0 || !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 4) { ForEach(0..<steps, id: \.self) { Capsule().fill($0 <= step ? Color.teal : Color.gray.opacity(0.4)).frame(height: 4) } }
            HStack {
                Button { step == 0 ? dismiss() : (step -= 1) } label: { Image(systemName: step == 0 ? "xmark" : "arrow.left") }
                Spacer()
                Button { step == steps - 1 ? save() : (step += 1) } label: { Text(step == steps - 1 ? "Save" : "Next").bold() }.disabled(!canNext)
            }.font(.title3)
            switch step {
            case 0:
                header("Set a new goal", "What do you want to accomplish? Be as specific as you can. Make it measurable if possible.")
                TextField("Example: Read two books every month.", text: $title, axis: .vertical).font(.title3).focused($focused)
            case 1:
                header("Select an inspiring image", "Pick a look that makes you feel something and lets you visualise your goal.")
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(goalThemes.indices, id: \.self) { i in
                        Button { theme = i } label: {
                            RoundedRectangle(cornerRadius: 14).fill(LinearGradient(colors: goalThemes[i], startPoint: .topLeading, endPoint: .bottomTrailing)).frame(height: 90)
                                .overlay { if theme == i { Image(systemName: "checkmark.circle.fill").font(.title).foregroundStyle(.white) } }
                        }
                    }
                }
            case 2:
                header("Select a category", "Categorize your goal")
                ScrollView { VStack(alignment: .leading, spacing: 10) {
                    ForEach(goalCategories, id: \.self) { c in
                        Button(c) { category = c }.font(.title.bold()).foregroundStyle(category == c ? Color.teal : Color.secondary)
                    }
                } }
            default:
                header("Make it real", "Why does this matter, and when do you want it done?")
                TextField("Why do you want this?", text: $why, axis: .vertical).lineLimit(3...6).textFieldStyle(.roundedBorder)
                Toggle("Set a target date", isOn: $hasDeadline)
                if hasDeadline { DatePicker("Target date", selection: $deadline, in: Date.now..., displayedComponents: .date) }
            }
            Spacer()
        }.padding().onAppear { focused = true }
    }
    private func header(_ t: String, _ s: String) -> some View {
        VStack(alignment: .leading, spacing: 6) { Text(t).font(.title2.bold()); Text(s).foregroundStyle(.secondary) }
    }
    private func save() {
        let g = Goal(title: title.trimmingCharacters(in: .whitespacesAndNewlines))
        g.themeIndex = theme; g.category = category; g.why = why
        g.deadline = hasDeadline ? deadline : nil
        context.insert(g)
        dismiss()
    }
}
