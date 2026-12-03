import SwiftUI
import SwiftData

struct SidebarView: View {
    @Binding var selection: SidebarSelection
    let shelves: [LibraryShelf]
    let tags: [Tag]
    let boards: [Board]
    let smartShelves: [SmartShelf]
    let items: [Item]
    let modelContext: ModelContext

    @State private var showNewShelf = false
    @State private var showNewTag = false
    @State private var showNewBoard = false
    @State private var showNewSmartShelf = false
    @State private var editingShelf: LibraryShelf? = nil

    private var tagCounts: [UUID: Int] {
        var result: [UUID: Int] = [:]
        for item in items where !item.isDeleted {
            for tag in item.tags {
                result[tag.id, default: 0] += 1
            }
        }
        return result
    }

    private var shelfCounts: [UUID: Int] {
        var result: [UUID: Int] = [:]
        for item in items where !item.isDeleted {
            for shelf in item.shelves {
                result[shelf.id, default: 0] += 1
            }
        }
        return result
    }

    var body: some View {
        List(selection: $selection) {
            Section("General") {
                Label("Library", systemImage: "tray.full")
                    .tag(SidebarSelection.library)
                Label("Recently Added", systemImage: "clock")
                    .tag(SidebarSelection.recentlyAdded)
                Label("Favorites", systemImage: "star")
                    .tag(SidebarSelection.favorites)
            }
            Section {
                HStack {
                    Text("Shelves").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                    Spacer()
                    Button { showNewShelf = true } label: { Image(systemName: "plus") }
                        .buttonStyle(.borderless)
                }
                ForEach(shelves.sorted(by: { $0.sortOrder < $1.sortOrder })) { shelf in
                    HStack(spacing: 6) {
                        Label {
                            Text(shelf.name)
                        } icon: {
                            Image(systemName: shelf.icon)
                                .foregroundStyle(Color(hex: shelf.colorHex) ?? .accentColor)
                        }
                        Spacer()
                        Text("\(shelfCounts[shelf.id] ?? 0)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Menu {
                            Button("Rename") { editingShelf = shelf }
                            Button("Edit Shelf") { editingShelf = shelf }
                            Button("Change Color") { editingShelf = shelf }
                            Button("Change Icon") { editingShelf = shelf }
                            Divider()
                            Button("Delete", role: .destructive) {
                                modelContext.delete(shelf)
                                try? modelContext.save()
                            }
                        } label: {
                            Image(systemName: "ellipsis")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .menuStyle(.borderlessButton)
                        .frame(width: 20)
                        .applyGlassIfAvailable()
                    .dropDestination(for: String.self) { items, _ in
                        for idStr in items {
                            if let uuid = UUID(uuidString: idStr) {
                                let descriptor = FetchDescriptor<Item>(predicate: #Predicate { $0.id == uuid })
                                if let item = (try? modelContext.fetch(descriptor))?.first {
                                    if !item.shelves.contains(where: { $0.id == shelf.id }) {
                                        item.shelves.append(shelf)
                                        try? modelContext.save()
                                    }
                                }
                            }
                        }
                        return true
                    }
                    }
                    .tag(SidebarSelection.shelf(shelf.id))
                    .contextMenu {
                        Button("Rename") { editingShelf = shelf }
                        Button("Edit Shelf") { editingShelf = shelf }
                        Button("Change Color") { editingShelf = shelf }
                        Button("Change Icon") { editingShelf = shelf }
                        Divider()
                        Button("Delete", role: .destructive) {
                            modelContext.delete(shelf)
                            try? modelContext.save()
                        }
                    }
                }
                .onMove { indices, newOffset in
                    var sorted = shelves.sorted(by: { $0.sortOrder < $1.sortOrder })
                    sorted.move(fromOffsets: indices, toOffset: newOffset)
                    for (i, s) in sorted.enumerated() {
                        s.sortOrder = i
                    }
                    try? modelContext.save()
                }
            }
            Section {
                HStack {
                    Text("Boards").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                    Spacer()
                    Button { showNewBoard = true } label: { Image(systemName: "plus") }
                        .buttonStyle(.borderless)
                }
                ForEach(boards.sorted(by: { $0.name < $1.name })) { board in
                    Label(board.name, systemImage: "rectangle.on.rectangle")
                        .tag(SidebarSelection.board(board.id))
                        .contextMenu {
                            Button("Delete", role: .destructive) {
                                modelContext.delete(board)
                                try? modelContext.save()
                            }
                        }
                }
            }
            Section {
                HStack {
                    Text("Smart Shelves").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                    Spacer()
                    Button { showNewSmartShelf = true } label: { Image(systemName: "plus") }
                        .buttonStyle(.borderless)
                }
                ForEach(smartShelves.sorted(by: { $0.name < $1.name })) { ss in
                    Label(ss.name, systemImage: ss.icon)
                        .tag(SidebarSelection.smartShelf(ss.id))
                        .contextMenu {
                            Button("Delete", role: .destructive) {
                                modelContext.delete(ss)
                                try? modelContext.save()
                            }
                        }
                }
            }
            Section {
                HStack {
                    Text("Tags").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                    Spacer()
                    Button { showNewTag = true } label: { Image(systemName: "plus") }
                        .buttonStyle(.borderless)
                }
                ForEach(tags.sorted(by: { $0.name < $1.name })) { tag in
                    Label {
                        HStack {
                            Text(tag.name)
                            Spacer()
                            Text("\(tagCounts[tag.id] ?? 0)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    } icon: {
                        Image(systemName: "tag")
                    }
                    .tag(SidebarSelection.tag(tag.id))
                    .contextMenu {
                        Button("Delete", role: .destructive) {
                            modelContext.delete(tag)
                            try? modelContext.save()
                        }
                    }
                }
            }
            Section {
                Label("Trash", systemImage: "trash")
                    .tag(SidebarSelection.trash)
            }
        }
        .listStyle(.sidebar)
        .sheet(isPresented: $showNewShelf) {
            ShelfEditorSheet(shelf: nil, modelContext: modelContext)
        }
        .sheet(isPresented: $showNewTag) {
            NewTagSheet(modelContext: modelContext, isPresented: $showNewTag)
        }
        .sheet(isPresented: $showNewBoard) {
            NewBoardSheet(modelContext: modelContext, isPresented: $showNewBoard)
        }
        .sheet(isPresented: $showNewSmartShelf) {
            NewSmartShelfSheet(modelContext: modelContext, isPresented: $showNewSmartShelf)
        }
        .sheet(item: $editingShelf) { shelf in
            ShelfEditorSheet(shelf: shelf, modelContext: modelContext)
        }
    }
}

struct NewTagSheet: View {
    let modelContext: ModelContext
    @Binding var isPresented: Bool
    @State private var name = ""

    var body: some View {
        VStack(spacing: 16) {
            Text("New Tag").font(.headline)
            TextField("Name", text: $name)
            HStack {
                Button("Cancel") { isPresented = false }
                Button("Create") {
                    let tag = Tag(name: name)
                    modelContext.insert(tag)
                    try? modelContext.save()
                    isPresented = false
                }
                .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 280)
    }
}

struct NewBoardSheet: View {
    let modelContext: ModelContext
    @Binding var isPresented: Bool
    @State private var name = ""
    var body: some View {
        VStack(spacing: 16) {
            Text("New Board").font(.headline)
            TextField("Name", text: $name)
            HStack {
                Button("Cancel") { isPresented = false }
                Button("Create") {
                    let b = Board(name: name)
                    modelContext.insert(b)
                    try? modelContext.save()
                    isPresented = false
                }
                .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 300)
    }
}
