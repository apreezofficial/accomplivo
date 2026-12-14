import SwiftUI
import SwiftData
import Charts

struct TodayView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Habit.title) private var habits: [Habit]
    @State private var adding = false
    @State private var title = ""
    private var completed: Int { habits.filter(\.completedToday).count }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(Date.now.formatted(.dateTime.weekday(.wide).month().day())).font(.subheadline).foregroundStyle(.secondary)
                        Text("Small steps, every day.").font(.largeTitle.bold())
                        ProgressView(value: Double(completed), total: Double(max(habits.count, 1)))
                        Text("\(completed) of \(habits.count) habits completed").font(.caption)
                    }.padding(22).frame(maxWidth: .infinity, alignment: .leading).foregroundStyle(.black).tint(.purple).background(Color(white: 0.92), in: RoundedRectangle(cornerRadius: 24))
                }
                if !habits.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Last 7 days").font(.title3.bold())
                        Chart(HabitStats.dailyCounts(habits.map(\.history)), id: \.day) { item in
                            BarMark(x: .value("Day", item.day, unit: .day), y: .value("Done", item.done))
                                .foregroundStyle(Color(red: 0.49, green: 0.29, blue: 0.98))
                        }
                        .chartYScale(domain: 0...max(habits.count, 1))
                        .chartXAxis { AxisMarks(values: .stride(by: .day)) { _ in AxisValueLabel(format: .dateTime.weekday(.narrow)) } }
                        .frame(height: 120)
                        Text("Best streak: \(habits.map(\.longestStreak).max() ?? 0) days").font(.caption).foregroundStyle(.secondary)
                    }.padding(16).frame(maxWidth: .infinity, alignment: .leading).background(Color(white: 0.14), in: RoundedRectangle(cornerRadius: 16))
                }
                VStack(alignment: .leading, spacing: 12) {
                    Text("Your habits").font(.title3.bold())
                    if habits.isEmpty { Text("Add your first habit to get started.").foregroundStyle(.secondary) }
                    ForEach(habits) { habit in
                        Button {
                            habit.toggleToday()
                        } label: {
                            HStack {
                                Label(habit.title, systemImage: habit.completedToday ? "checkmark.circle.fill" : "circle")
                                Spacer()
                                if habit.streak > 0 {
                                    Label("\(habit.streak)", systemImage: "flame.fill").font(.subheadline.bold()).foregroundStyle(.orange)
                                }
                            }.contentShape(Rectangle())
                        }.buttonStyle(.plain).padding(16).frame(maxWidth: .infinity, alignment: .leading).background(Color(white: 0.14), in: RoundedRectangle(cornerRadius: 16))
                    }.contextMenu { Button("Manage habits") { adding = true } }
                }
            }
                }.padding(20)
            .background(Color(white: 0.06))
            .navigationTitle("Today")
            .toolbar { Button("Add habit", systemImage: "plus") { adding = true } }
            .alert("New habit", isPresented: $adding) {
                TextField("Habit name", text: $title)
                Button("Add") {
                    let value = title.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !value.isEmpty { context.insert(Habit(title: value)) }
                    title = ""
                }
                Button("Cancel", role: .cancel) { title = "" }
            }
        }
    }
}
