import SwiftUI
import SwiftData
import PhotosUI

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
            if let d = goal.imageData, let ui = UIImage(data: d) {
                Image(uiImage: ui).resizable().scaledToFill().overlay(Color.black.opacity(0.35))
            }
            Text(goal.title).font(.subheadline.bold()).multilineTextAlignment(.center).padding(8).foregroundStyle(.white)
            if goal.achieved { Image(systemName: "checkmark.circle.fill").font(.title).foregroundStyle(.white).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing).padding(8) }
        }.frame(height: 110).frame(maxWidth: .infinity).clipped().clipShape(RoundedRectangle(cornerRadius: 14)).opacity(goal.achieved ? 0.7 : 1)
    }
}

struct GoalDetailView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Bindable var goal: Goal
    @State private var noteText = ""
    @State private var noteDate = Date.now
    @State private var photo: PhotosPickerItem?
    var body: some View {
        Form {
            Section {
                if let d = goal.imageData, let ui = UIImage(data: d) {
                    Image(uiImage: ui).resizable().scaledToFill().frame(height: 160).frame(maxWidth: .infinity).clipped().clipShape(RoundedRectangle(cornerRadius: 12))
                }
                TextField("Goal", text: $goal.title, axis: .vertical).font(.title2.bold())
                Picker("Category", selection: $goal.category) { ForEach(goalCategories, id: \.self) { Text($0) } }
                PhotosPicker(selection: $photo, matching: .images) { Label(goal.imageData == nil ? "Add photo" : "Change photo", systemImage: "photo") }
            }
            Section("Why it matters") { TextField("Why do you want this?", text: $goal.why, axis: .vertical) }
            Section("Target date") {
                Toggle("Has target date", isOn: Binding(get: { goal.deadline != nil }, set: { goal.deadline = $0 ? (goal.deadline ?? .now) : nil }))
                if goal.deadline != nil { DatePicker("Date", selection: Binding(get: { goal.deadline ?? .now }, set: { goal.deadline = $0 }), displayedComponents: .date) }
            }
            Section("Notes") {
                ForEach(goal.notes.sorted { $0.date > $1.date }) { n in
                    VStack(alignment: .leading, spacing: 4) { Text(n.text); Text(n.date.formatted(date: .abbreviated, time: .omitted)).font(.caption).foregroundStyle(.secondary) }
                }.onDelete { offsets in
                    let sorted = goal.notes.sorted { $0.date > $1.date }
                    let ids = Set(offsets.map { sorted[$0].id })
                    goal.notes.removeAll { ids.contains($0.id) }
                }
                TextField("Add a note", text: $noteText, axis: .vertical)
                DatePicker("Note date", selection: $noteDate, displayedComponents: .date)
                Button("Save note") {
                    let t = noteText.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !t.isEmpty else { return }
                    goal.notes.append(GoalNote(text: t, date: noteDate)); noteText = ""; noteDate = .now
                }.disabled(noteText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            Section { Toggle("Achieved", isOn: $goal.achieved) }
            Section { Button("Delete goal", role: .destructive) { context.delete(goal); dismiss() } }
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: photo) { _, item in Task { if let d = try? await item?.loadTransferable(type: Data.self) { goal.imageData = compressed(d) } } }
    }
}

func compressed(_ data: Data) -> Data {
    guard let ui = UIImage(data: data) else { return data }
    let scale = min(1, 1000 / max(ui.size.width, ui.size.height))
    let size = CGSize(width: ui.size.width * scale, height: ui.size.height * scale)
    return UIGraphicsImageRenderer(size: size).jpegData(withCompressionQuality: 0.8) { _ in ui.draw(in: CGRect(origin: .zero, size: size)) }
}

struct NewGoalFlow: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var step = 0
    @State private var title = ""
    @State private var theme = 0
    @State private var photo: PhotosPickerItem?
    @State private var imageData: Data?
    @State private var notes = ""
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
                PhotosPicker(selection: $photo, matching: .images) {
                    Group {
                        if let d = imageData, let ui = UIImage(data: d) { Image(uiImage: ui).resizable().scaledToFill().frame(height: 160).frame(maxWidth: .infinity).clipped() }
                        else { Label("Choose from your photos", systemImage: "photo.on.rectangle").frame(height: 90).frame(maxWidth: .infinity).background(Color.gray.opacity(0.25)) }
                    }.clipShape(RoundedRectangle(cornerRadius: 14))
                }
                Text("Or pick a colour").font(.subheadline).foregroundStyle(.secondary)
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(goalThemes.indices, id: \.self) { i in
                        Button { theme = i; imageData = nil } label: {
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
                TextField("Notes (optional)", text: $notes, axis: .vertical).lineLimit(2...5).textFieldStyle(.roundedBorder)
                Toggle("Set a target date", isOn: $hasDeadline)
                if hasDeadline { DatePicker("Target date", selection: $deadline, in: Date.now..., displayedComponents: .date) }
            }
            Spacer()
        }.padding().contentShape(Rectangle()).onTapGesture { UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil) }.onAppear { focused = true }
        .onChange(of: photo) { _, item in Task { if let d = try? await item?.loadTransferable(type: Data.self) { imageData = compressed(d) } } }
    }
    private func header(_ t: String, _ s: String) -> some View {
        VStack(alignment: .leading, spacing: 6) { Text(t).font(.title2.bold()); Text(s).foregroundStyle(.secondary) }
    }
    private func save() {
        let g = Goal(title: title.trimmingCharacters(in: .whitespacesAndNewlines))
        g.themeIndex = theme; g.imageData = imageData
        let n = notes.trimmingCharacters(in: .whitespacesAndNewlines); if !n.isEmpty { g.notes = [GoalNote(text: n)] }
        g.category = category; g.why = why
        g.deadline = hasDeadline ? deadline : nil
        context.insert(g)
        dismiss()
    }
}
