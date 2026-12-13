import SwiftUI
import SwiftData

struct GoalsView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Goal.title) private var goals: [Goal]
    @State private var adding = false
    @State private var title = ""
    var body: some View {
        NavigationStack {
            List {
                if goals.isEmpty { ContentUnavailableView("Dream bigger", systemImage: "target", description: Text("Add a goal and start working towards it.")) }
                ForEach(goals) { goal in
                    Button { goal.achieved.toggle() } label: {
                        Label(goal.title, systemImage: goal.achieved ? "checkmark.circle.fill" : "circle")
                    }.buttonStyle(.plain)
                }.onDelete { offsets in
                    for index in offsets { context.delete(goals[index]) }
                }
            }
            .navigationTitle("Goals")
            .toolbar { Button("Add goal", systemImage: "plus") { adding = true } }
            .alert("New goal", isPresented: $adding) {
                TextField("Goal name", text: $title)
                Button("Add") {
                    let value = title.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !value.isEmpty { context.insert(Goal(title: value)) }
                    title = ""
                }
                Button("Cancel", role: .cancel) { title = "" }
            }
        }
    }
}
