import SwiftUI
import SwiftData
import PhotosUI

struct VisionView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \VisionItem.createdAt, order: .reverse) private var items: [VisionItem]
    @State private var picks: [PhotosPickerItem] = []
    @State private var loading = false
    @State private var showText = false
    @State private var newText = ""
    @State private var viewing: VisionItem?

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        NavigationStack {
            ScrollView {
                if items.isEmpty {
                    ContentUnavailableView("Picture your future", systemImage: "photo.on.rectangle",
                        description: Text("Tap + to pin photos and intentions to your board."))
                        .padding(.top, 80)
                } else {
                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(items) { item in
                            Button { viewing = item } label: { VisionTile(item: item) }
                                .buttonStyle(.plain)
                                .contextMenu { Button("Delete", role: .destructive) { context.delete(item) } }
                        }
                    }.padding(12)
                }
            }
            .navigationTitle("Vision")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        PhotosPicker(selection: $picks, maxSelectionCount: 20, matching: .images) {
                            Label("Pin photos", systemImage: "photo.badge.plus")
                        }
                        Button { newText = ""; showText = true } label: { Label("Pin a text vision", systemImage: "text.quote") }
                    } label: {
                        if loading { ProgressView() } else { Image(systemName: "plus") }
                    }
                }
            }
            .onChange(of: picks) { _, new in
                guard !new.isEmpty else { return }
                loading = true
                Task {
                    for p in new {
                        if let data = try? await p.loadTransferable(type: Data.self) {
                            context.insert(VisionItem(title: "", photo: compressed(data)))
                        }
                    }
                    try? context.save()
                    picks = []
                    loading = false
                }
            }
            .sheet(isPresented: $showText) {
                TextEntrySheet(title: "Pin a vision", placeholder: "Your vision", text: $newText) {
                    let t = newText.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !t.isEmpty { context.insert(VisionItem(title: t, photo: nil)); try? context.save() }
                }
            }
            .fullScreenCover(item: $viewing) { item in VisionViewer(start: item, items: items) }
        }
    }
}

struct VisionTile: View {
    let item: VisionItem
    var body: some View {
        ZStack(alignment: .bottomLeading) {
            if let data = item.photo, let image = UIImage(data: data) {
                Color.clear.aspectRatio(0.8, contentMode: .fit)
                    .overlay { Image(uiImage: image).resizable().scaledToFill() }
                    .clipped()
                if !item.title.isEmpty {
                    Text(item.title).font(.footnote.weight(.semibold)).foregroundStyle(.white)
                        .padding(8).frame(maxWidth: .infinity, alignment: .leading)
                        .background(LinearGradient(colors: [.clear, .black.opacity(0.7)], startPoint: .top, endPoint: .bottom))
                }
            } else {
                LinearGradient(colors: [.purple.opacity(0.6), .blue.opacity(0.5)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    .aspectRatio(0.8, contentMode: .fit)
                    .overlay { Text(item.title).font(.headline).multilineTextAlignment(.center).padding(12) }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

struct VisionViewer: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let items: [VisionItem]
    @State private var current: PersistentIdentifier
    @State private var editing: VisionItem?
    @State private var caption = ""
    @State private var confirmDelete = false

    init(start: VisionItem, items: [VisionItem]) {
        self.items = items
        _current = State(initialValue: start.persistentModelID)
    }

    var body: some View {
        ZStack(alignment: .top) {
            Color.black.ignoresSafeArea()
            TabView(selection: $current) {
                ForEach(items) { item in
                    VStack(spacing: 12) {
                        Spacer()
                        if let data = item.photo, let image = UIImage(data: data) {
                            Image(uiImage: image).resizable().scaledToFit()
                        }
                        if !item.title.isEmpty {
                            Text(item.title).font(.title3.weight(.semibold)).multilineTextAlignment(.center).padding(.horizontal)
                        }
                        Text(item.createdAt.formatted(date: .abbreviated, time: .omitted)).font(.caption).foregroundStyle(.secondary)
                        Spacer()
                    }.tag(item.persistentModelID)
                }
            }.tabViewStyle(.page(indexDisplayMode: .never)).ignoresSafeArea(edges: .bottom)

            HStack {
                Button { dismiss() } label: { Image(systemName: "xmark").padding(12).background(.ultraThinMaterial, in: Circle()) }
                Spacer()
                Button { startEdit() } label: { Image(systemName: "pencil").padding(12).background(.ultraThinMaterial, in: Circle()) }
                Button(role: .destructive) { confirmDelete = true } label: { Image(systemName: "trash").padding(12).background(.ultraThinMaterial, in: Circle()) }
            }.padding(.horizontal).foregroundStyle(.white)
        }
        .sheet(isPresented: Binding(get: { editing != nil }, set: { if !$0 { editing = nil } })) {
            TextEntrySheet(title: "Edit caption", placeholder: "Caption", text: $caption, allowEmpty: true) {
                editing?.title = caption.trimmingCharacters(in: .whitespacesAndNewlines); try? context.save()
            }
        }
        .confirmationDialog("Remove this from your vision board?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) { deleteCurrent() }
        }
    }

    private func startEdit() {
        guard let item = items.first(where: { $0.persistentModelID == current }) else { return }
        caption = item.title; editing = item
    }

    private func deleteCurrent() {
        guard let idx = items.firstIndex(where: { $0.persistentModelID == current }) else { return }
        let item = items[idx]
        if items.count == 1 { dismiss() } else { current = items[idx == 0 ? 1 : idx - 1].persistentModelID }
        context.delete(item)
        try? context.save()
    }
}

struct TextEntrySheet: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    let placeholder: String
    @Binding var text: String
    var allowEmpty = false
    let onSave: () -> Void
    @FocusState private var focused: Bool
    var body: some View {
        NavigationStack {
            Form { TextField(placeholder, text: $text, axis: .vertical).lineLimit(1...4).focused($focused) }
                .navigationTitle(title).navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") { onSave(); dismiss() }
                            .disabled(!allowEmpty && text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
                .onAppear { focused = true }
        }
        .presentationDetents([.medium])
    }
}
