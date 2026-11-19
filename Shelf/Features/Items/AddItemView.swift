import SwiftUI
import SwiftData
import UniformTypeIdentifiers
import AppKit

struct AddMenu: View {
    @Bindable var vm: LibraryViewModel
    let modelContext: ModelContext

    var body: some View {
        Menu {
            Button("Link / URL") { vm.addType = .link; vm.showAddSheet = true }
            Button("Note") { vm.addType = .note; vm.showAddSheet = true }
            Button("Quote") { vm.addType = .quote; vm.showAddSheet = true }
            Button("Place") { vm.addType = .place; vm.showAddSheet = true }
            Button("Idea") { vm.addType = .idea; vm.showAddSheet = true }
            Divider()
            Button("Files...") { pickFiles() }
        } label: {
            Label("Add", systemImage: "plus")
        }
        .applyGlassIfAvailable()
    }

    private func pickFiles() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        if panel.runModal() == .OK {
            for url in panel.urls {
                createItemFromFile(url: url, modelContext: modelContext)
            }
        }
    }

    private func pickImages() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.allowedContentTypes = [.image]
        if panel.runModal() == .OK {
            for url in panel.urls {
                createItemFromFile(url: url, modelContext: modelContext)
            }
        }
    }
}

struct SortMenu: View {
    @Bindable var vm: LibraryViewModel
    var body: some View {
        Menu {
            ForEach(SortOption.allCases) { opt in
                Button {
                    vm.sortOption = opt
                } label: {
                    if vm.sortOption == opt {
                        Label(opt.label, systemImage: "checkmark")
                    } else {
                        Text(opt.label)
                    }
                }
            }
        } label: {
            Label("Sort", systemImage: "arrow.up.arrow.down")
        }
    }
}

struct AddItemSheet: View {
    @Bindable var vm: LibraryViewModel
    let modelContext: ModelContext
    let shelves: [LibraryShelf]
    let tags: [Tag]

    @State private var title = ""
    @State private var urlText = ""
    @State private var noteText = ""
    @State private var quoteText = ""
    @State private var quoteAuthor = ""
    @State private var placeName = ""
    @State private var ideaText = ""
    @State private var type: ItemType = .link
    @State private var isFetching = false
    @State private var duplicateItem: Item? = nil
    @State private var showDuplicateAlert = false
    @State private var selectedShelfIDs: Set<UUID> = []

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Add Item").font(.title2.weight(.semibold))
            Picker("Type", selection: $type) {
                ForEach(ItemType.allCases) { t in
                    Label(t.displayName, systemImage: t.symbol).tag(t)
                }
            }
            .pickerStyle(.menu)
            .onChange(of: vm.addType) { _, new in
                if let new { type = new; vm.addType = nil }
            }
            .onAppear {
                if let t = vm.addType { type = t; vm.addType = nil }
            }

            switch type {
            case .link, .article:
                TextField("URL", text: $urlText)
                    .textFieldStyle(.roundedBorder)
                HStack {
                    Button(isFetching ? "Fetching..." : "Fetch Metadata") {
                        fetchMetadata()
                    }
                    .disabled(urlText.isEmpty || isFetching)
                    Spacer()
                }
                TextField("Title", text: $title).textFieldStyle(.roundedBorder)
                TextEditor(text: $noteText)
                    .frame(minHeight: 60)
                    .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(.quaternary))
            case .note:
                TextField("Title", text: $title).textFieldStyle(.roundedBorder)
                TextEditor(text: $noteText)
                    .frame(minHeight: 120)
                    .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(.quaternary))
            case .quote:
                TextEditor(text: $quoteText)
                    .frame(minHeight: 80)
                    .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(.quaternary))
                TextField("Author", text: $quoteAuthor).textFieldStyle(.roundedBorder)
                TextField("Title / Source", text: $title).textFieldStyle(.roundedBorder)
            case .place:
                TextField("Place Name", text: $placeName).textFieldStyle(.roundedBorder)
                TextField("Title", text: $title).textFieldStyle(.roundedBorder)
                TextEditor(text: $noteText).frame(minHeight: 60).overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(.quaternary))
            case .idea:
                TextField("Title", text: $title).textFieldStyle(.roundedBorder)
                TextEditor(text: $ideaText).frame(minHeight: 100).overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(.quaternary))
            default:
                TextField("Title", text: $title).textFieldStyle(.roundedBorder)
                TextEditor(text: $noteText).frame(minHeight: 60).overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(.quaternary))
            }

            if !shelves.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Shelves").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(shelves.sorted(by: { $0.name < $1.name })) { shelf in
                                Button {
                                    if selectedShelfIDs.contains(shelf.id) {
                                        selectedShelfIDs.remove(shelf.id)
                                    } else {
                                        selectedShelfIDs.insert(shelf.id)
                                    }
                                } label: {
                                    Text(shelf.name)
                                        .font(.caption)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(selectedShelfIDs.contains(shelf.id) ? Color.accentColor.opacity(0.2) : Color.secondary.opacity(0.1), in: Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }

            HStack {
                Spacer()
                Button("Cancel") { vm.showAddSheet = false }
                Button("Add") { addItem() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(!canAdd)
            }
        }
        .padding(20)
        .frame(width: 520, height: 480)
        .alert("Duplicate Found", isPresented: $showDuplicateAlert, presenting: duplicateItem) { dup in
            Button("Open Existing") {
                vm.selectedItem = dup
                vm.showInspector = true
                vm.showAddSheet = false
            }
            Button("Cancel", role: .cancel) { }
        } message: { dup in
            Text("A similar item already exists: \(dup.title)")
        }
    }

    private var canAdd: Bool {
        switch type {
        case .link, .article: return !urlText.trimmingCharacters(in: .whitespaces).isEmpty
        case .note: return !noteText.trimmingCharacters(in: .whitespaces).isEmpty || !title.isEmpty
        default: return !title.trimmingCharacters(in: .whitespaces).isEmpty || !noteText.isEmpty || !quoteText.isEmpty || !ideaText.isEmpty || !placeName.isEmpty
        }
    }

    private func fetchMetadata() {
        guard let url = URL(string: urlText) else { return }
        isFetching = true
        Task {
            let meta = await MetadataService.shared.fetch(for: url)
            await MainActor.run {
                if let t = meta.title, !t.isEmpty { title = t }
                if let d = meta.description { noteText = d }
                isFetching = false
                if let imgURL = meta.imageURL {
                    // store preview async after item creation? We'll handle in addItem by re-fetching? Simpler: store now in temp not linked.
                }
            }
        }
    }

    private func addItem() {
        if type == .link || type == .article {
            let existingItems = (try? modelContext.fetch(FetchDescriptor<Item>())) ?? []
            if let dup = DuplicateChecker.findDuplicateLink(url: urlText, in: existingItems) {
                duplicateItem = dup
                showDuplicateAlert = true
                return
            }
        }
        let item = Item(title: title.isEmpty ? defaultTitle : title, type: type)
        switch type {
        case .link, .article:
            if let url = URL(string: urlText) {
                item.sourceURL = url.absoluteString
                item.domain = url.host
                // preview image fetch
                Task {
                    let meta = await MetadataService.shared.fetch(for: url)
                    await MainActor.run {
                        if let t = meta.title, !t.isEmpty, title.isEmpty { item.title = t }
                        if let d = meta.description { if item.note == nil { item.itemDescription = d } }
                    }
                    if let imgURL = meta.imageURL {
                        if let data = await MetadataService.shared.downloadImage(from: imgURL) {
                            let ext = imgURL.pathExtension.isEmpty ? "jpg" : imgURL.pathExtension
                            if let filename = try? FileStorageService.shared.storePreviewData(data, suggestedExtension: ext) {
                                await MainActor.run {
                                    item.previewImageFilename = filename
                                    try? modelContext.save()
                                }
                            }
                        }
                    }
                }
            }
            item.note = noteText.isEmpty ? nil : noteText
            item.itemDescription = noteText.isEmpty ? nil : noteText
        case .note:
            item.note = noteText
            item.itemDescription = noteText
        case .quote:
            item.quoteText = quoteText
            item.quoteAuthor = quoteAuthor.isEmpty ? nil : quoteAuthor
            item.note = title.isEmpty ? nil : title
        case .place:
            item.placeName = placeName
            item.note = noteText.isEmpty ? nil : noteText
        case .idea:
            item.note = ideaText
            item.itemDescription = ideaText
        default:
            item.note = noteText.isEmpty ? nil : noteText
        }
        for sid in selectedShelfIDs {
            if let shelf = shelves.first(where: { $0.id == sid }), !item.shelves.contains(where: { $0.id == shelf.id }) {
                item.shelves.append(shelf)
            }
        }
        modelContext.insert(item)
        try? modelContext.save()
        selectedShelfIDs.removeAll()
        vm.showAddSheet = false
        // reset
        title = ""; urlText = ""; noteText = ""; quoteText = ""; quoteAuthor = ""; placeName = ""; ideaText = ""
    }

    private var defaultTitle: String {
        switch type {
        case .link, .article: return urlText
        case .note: return "Note"
        case .quote: return quoteAuthor.isEmpty ? "Quote" : "Quote by \(quoteAuthor)"
        case .place: return placeName.isEmpty ? "Place" : placeName
        case .idea: return "Idea"
        default: return type.displayName
        }
    }
}
