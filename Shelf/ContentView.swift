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
        .inspector(isPresented: $vm.showInspector) {
            InspectorView(item: vm.selectedItem, shelves: shelves, tags: tags, modelContext: modelContext)
                .inspectorColumnWidth(min: 260, ideal: 320, max: 400)
        }
        .searchable(text: $vm.searchText, placement: .toolbar, prompt: "Search library")
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                if vm.selection != .settings {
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
                    SortMenu(vm: vm)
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
            KeyboardShortcutsView(vm: vm, shelves: shelves, modelContext: modelContext)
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
        case .settings:
            SettingsView(items: items, shelves: shelves, tags: tags, modelContext: modelContext)
        default:
            LibraryView(vm: vm, items: items, shelves: shelves, tags: tags, smartShelves: smartShelves, modelContext: modelContext)
        }
    }

    private var showViewToggle: Bool {
        switch vm.selection {
        case .board, .settings: return false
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
    let type = itemType(for: url)
    let item = Item(title: url.lastPathComponent, type: type)
    item.sourceURL = url.absoluteString
    if type != .link && type != .note {
        if let stored = try? FileStorageService.shared.storeAttachment(from: url) {
            let att = Attachment(filename: stored.filename, originalName: url.lastPathComponent, fileSize: stored.size)
            att.item = item
            item.attachments.append(att)
            modelContext.insert(att)
        }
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

private func itemType(for url: URL) -> ItemType {
    let ext = url.pathExtension.lowercased()
    let imageExts = ["jpg","jpeg","png","gif","heic","webp","tiff","bmp"]
    let videoExts = ["mp4","mov","m4v","avi","mkv"]
    let audioExts = ["mp3","m4a","aac","wav","flac","aiff"]
    if imageExts.contains(ext) { return .image }
    if videoExts.contains(ext) { return .video }
    if audioExts.contains(ext) { return .music }
    if ext == "pdf" { return .pdf }
    if ["doc","docx","pages","numbers","key","ppt","pptx","xls","xlsx"].contains(ext) { return .document }
    if ["txt","md","rtf"].contains(ext) { return .note }
    return .file
}
