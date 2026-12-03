import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var items: [Item]
    @Query private var shelves: [LibraryShelf]
    @Query private var tags: [Tag]
    @Query private var boards: [Board]
    @Query private var smartShelves: [SmartShelf]

    @State private var vm = LibraryViewModel()
    @State private var columnVisibility: NavigationSplitViewVisibility = .all
    @AppStorage("appearance") private var appearance: String = "system"

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            SidebarView(selection: $vm.selection, shelves: shelves, tags: tags, boards: boards, smartShelves: smartShelves, items: items, modelContext: modelContext)
                .navigationSplitViewColumnWidth(min: 210, ideal: 250, max: 320)
        } detail: {
            detailView
        }
        .onAppear {
            vm.viewMode = ViewMode(rawValue: UserDefaults.standard.string(forKey: "defaultViewMode") ?? ViewMode.grid.rawValue) ?? .grid
            vm.sortOption = SortOption(rawValue: UserDefaults.standard.string(forKey: "defaultSortOption") ?? SortOption.dateNewest.rawValue) ?? .dateNewest
        }
        .inspector(isPresented: $vm.showInspector) {
            InspectorView(item: vm.selectedItem, shelves: shelves, tags: tags, modelContext: modelContext)
                .inspectorColumnWidth(min: 260, ideal: 320, max: 400)
        }
        .searchable(text: $vm.searchText, placement: .toolbar, prompt: "Search library")
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                AddMenu(vm: vm, modelContext: modelContext)
                if showViewToggle {
                    Picker("View", selection: $vm.viewMode) {
                        ForEach(ViewMode.allCases) { mode in
                            Label(mode.rawValue.capitalized, systemImage: mode.symbol).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                }
                Menu {
                    Button("Export Library...") { ExportImportService.export(context: modelContext) }
                    Button("Import Library...") { ExportImportService.importLibrary(context: modelContext) }
                } label: {
                    Label("Library", systemImage: "externaldrive")
                }
            }
        }
        .sheet(isPresented: $vm.showAddSheet) {
            AddItemSheet(vm: vm, modelContext: modelContext, shelves: shelves, tags: tags)
        }
        .sheet(isPresented: $vm.showNewShelfSheet) {
            ShelfEditorSheet(shelf: nil, modelContext: modelContext)
        }
        .background {
            KeyboardShortcutsView(vm: vm, modelContext: modelContext)
        }
        .preferredColorScheme(appearance == "light" ? .light : (appearance == "dark" ? .dark : nil))
        .onDrop(of: [.fileURL, .url], isTargeted: nil) { providers in
            handleDrop(providers: providers, modelContext: modelContext)
            return true
        }
    }

    @ViewBuilder
    private var detailView: some View {
        switch vm.selection {
        case .board(let id):
            if let board = boards.first(where: { $0.id == id }) {
                BoardView(board: board, items: items, modelContext: modelContext)
            } else {
                ContentUnavailableView("Board not found", systemImage: "rectangle.on.rectangle")
            }
        default:
            LibraryView(vm: vm, items: items, shelves: shelves, tags: tags, smartShelves: smartShelves, modelContext: modelContext)
        }
    }

    private var showViewToggle: Bool {
        switch vm.selection {
        case .board: return false
        default: return true
        }
    }

    @MainActor
    private func handleDrop(providers: [NSItemProvider], modelContext: ModelContext) {
        nonisolated(unsafe) let ctx = modelContext
        for provider in providers {
            if provider.hasItemConformingToTypeIdentifier("public.file-url") {
                provider.loadItem(forTypeIdentifier: "public.file-url", options: nil) { item, _ in
                    guard let data = item as? Data, let url = URL(dataRepresentation: data, relativeTo: nil) else { return }
                    Task { @MainActor in
                        createItemFromFile(url: url, modelContext: ctx)
                    }
                }
            } else if provider.hasItemConformingToTypeIdentifier("public.url") {
                provider.loadItem(forTypeIdentifier: "public.url", options: nil) { item, _ in
                    guard let data = item as? Data, let url = URL(dataRepresentation: data, relativeTo: nil) else { return }
                    Task { @MainActor in
                        createItemFromURL(url: url, modelContext: ctx)
                    }
                }
            }
        }
    }
}

func createItemFromFile(url: URL, modelContext: ModelContext) {
    let accessed = url.startAccessingSecurityScopedResource()
    defer { if accessed { url.stopAccessingSecurityScopedResource() } }

    let type = itemType(for: url)
    let item = Item(title: url.deletingPathExtension().lastPathComponent.isEmpty ? url.lastPathComponent : url.deletingPathExtension().lastPathComponent, type: type)
    item.sourceURL = url.absoluteString
    item.originalFilePath = url.path

    do {
        let stored = try FileStorageService.shared.storeAttachment(from: url)
        item.fileSize = stored.size
        item.mimeType = stored.mimeType
        item.pageCount = stored.pageCount
        let att = Attachment(filename: stored.filename, originalName: stored.originalName, mimeType: stored.mimeType, fileSize: stored.size)
        att.item = item
        item.attachments.append(att)
        modelContext.insert(att)
        // For text-like notes imported as files, keep as note/file based on type; title already set.
    } catch {
        // If copy fails, still don't pretend success silently - create item with error note? Better skip creating broken file item.
        print("Failed to import file: \(error)")
        return
    }

    modelContext.insert(item)
    try? modelContext.save()
}

func createItemFromURL(url: URL, modelContext: ModelContext) {
    let item = Item(title: url.absoluteString, type: .link)
    item.sourceURL = url.absoluteString
    item.domain = url.host
    modelContext.insert(item)
    try? modelContext.save()
    Task {
        let meta = await MetadataService.shared.fetch(for: url)
        await MainActor.run {
            item.title = meta.title ?? item.title
            item.itemDescription = meta.description
            item.domain = meta.domain ?? item.domain
            try? modelContext.save()
        }
    }
}

func itemType(for url: URL) -> ItemType {
    if let utType = UTType(filenameExtension: url.pathExtension) {
        if utType.conforms(to: .pdf) { return .pdf }
        if utType.conforms(to: .image) { return .image }
        if utType.conforms(to: .movie) || utType.conforms(to: .video) { return .video }
        if utType.conforms(to: .audio) { return .music }
        if utType.conforms(to: .plainText) || utType.conforms(to: .rtf) { return .note }
    }
    let ext = url.pathExtension.lowercased()
    let docExts = ["doc","docx","pages","numbers","key","ppt","pptx","xls","xlsx","csv","odt","ods","odp"]
    if docExts.contains(ext) { return .document }
    if ext == "pdf" { return .pdf }
    return .file
}
