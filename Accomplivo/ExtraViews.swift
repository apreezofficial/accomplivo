import SwiftUI
import SwiftData
import PhotosUI

@Model final class VisionItem {
    var title: String
    @Attribute(.externalStorage) var photo: Data?
    init(title: String, photo: Data?) { self.title = title; self.photo = photo }
}
@Model final class Partner {
    var name: String
    var commitment: String
    init(name: String, commitment: String) { self.name = name; self.commitment = commitment }
}
struct VisionView: View {
    @Environment(\.modelContext) private var context
    @Query private var items: [VisionItem]
    @State private var title = ""
    @State private var selection: PhotosPickerItem?
    @State private var photo: Data?
    @State private var adding = false
    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150))]) {
                    ForEach(items) { item in
                        VStack(alignment: .leading) {
                            if let data = item.photo, let image = UIImage(data: data) {
                                Image(uiImage: image).resizable().scaledToFill().frame(height: 150).clipped()
                            } else { Image(systemName: "sparkles").font(.largeTitle).frame(height: 150).frame(maxWidth: .infinity) }
                            Text(item.title).font(.headline).padding(8)
                        }.background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16)).clipShape(RoundedRectangle(cornerRadius: 16))
                        .contextMenu { Button("Delete", role: .destructive) { context.delete(item) } }
                    }
                }.padding()
                if items.isEmpty { ContentUnavailableView("Picture your future", systemImage: "photo.on.rectangle", description: Text("Add images and intentions to your board.")) }
            }.navigationTitle("Vision")
            .toolbar { Button("Add", systemImage: "plus") { adding = true } }
            .sheet(isPresented: $adding) {
                NavigationStack {
                    Form {
                        TextField("Your vision", text: $title)
                        PhotosPicker(selection: $selection, matching: .images) { Label("Choose photo", systemImage: "photo") }
                        if let photo, let image = UIImage(data: photo) { Image(uiImage: image).resizable().scaledToFit().frame(height: 180) }
                    }.navigationTitle("New vision")
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) { Button("Cancel") { adding = false } }
                        ToolbarItem(placement: .confirmationAction) { Button("Save") {
                            context.insert(VisionItem(title: title.trimmingCharacters(in: .whitespacesAndNewlines), photo: photo))
                            adding = false
                        }.disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) }
                    }
                    .task(id: selection) { photo = try? await selection?.loadTransferable(type: Data.self) }
                }
            }.onChange(of: adding) { _, open in if !open { title = ""; selection = nil; photo = nil } }
        }
    }
}
struct TogetherView: View {
    @Environment(\.modelContext) private var context
    @Query private var partners: [Partner]
    @State private var name = ""
    @State private var commitment = ""
    var body: some View {
        NavigationStack {
            List {
                Section("Accountability partners (local)") {
                    ForEach(partners) { partner in
                        VStack(alignment: .leading) {
                            Text(partner.name).font(.headline)
                            Text(partner.commitment).foregroundStyle(.secondary)
                            ShareLink(item: "Let's work on this together: " + partner.commitment)
                        }
                    }.onDelete { offsets in for i in offsets { context.delete(partners[i]) } }
                }
                Section("Add a partner") {
                    TextField("Name", text: $name)
                    TextField("Shared commitment", text: $commitment)
                    Button("Add partner") {
                        context.insert(Partner(name: name, commitment: commitment))
                        name = ""; commitment = ""
                    }.disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || commitment.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                Section { Text("Partners are stored on this device. Share a commitment using Messages or another app. Live syncing is not enabled.").font(.footnote).foregroundStyle(.secondary) }
            }.navigationTitle("Together")
        }
    }
}
struct ProfileView: View {
    @AppStorage("profileName") private var name = ""
    @Query private var habits: [Habit]
    @Query private var goals: [Goal]
    var body: some View {
        NavigationStack {
            Form {
                AccountView()
                ReminderSettings()
                Section { DisclosureGroup("Your profile") { TextField("Your name", text: $name) } }
                Section { DisclosureGroup("Your progress") {
                    LabeledContent("Habits", value: String(habits.count))
                    LabeledContent("Completed today", value: String(habits.filter(\.completedToday).count))
                    LabeledContent("Goals achieved", value: String(goals.filter(\.achieved).count))
                } }
                Section { DisclosureGroup("About") { Text("accomplivo.").font(.title.bold()); Text("Small steps. Meaningful progress.").foregroundStyle(.secondary); Link("Built by ap", destination: URL(string: "https://apcodesphere.xyz")!).font(.footnote.weight(.semibold)) } }
            }.navigationTitle("Profile")
        }
    }
}
