import SwiftUI
import SwiftData

struct LibraryView: View {
    @Bindable var vm: LibraryViewModel
    let items: [Item]
    let shelves: [LibraryShelf]
    let tags: [Tag]
    let smartShelves: [SmartShelf]
    let modelContext: ModelContext

    private var displayed: [Item] {
        if case .smartShelf(let id) = vm.selection, let ss = smartShelves.first(where: { $0.id == id }) {
            var result = items.filter { !$0.isDeleted && SmartShelfEvaluator.matches(item: $0, rules: ss.config.rules) }
            let q = vm.searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if !q.isEmpty {
                result = result.filter { item in
                    item.title.lowercased().contains(q) || (item.itemDescription?.lowercased().contains(q) ?? false) || (item.note?.lowercased().contains(q) ?? false)
                }
            }
            return result
        }
        return vm.filteredItems(from: items, shelves: shelves, tags: tags)
    }

    private var totalCount: Int {
        items.filter { !$0.isDeleted }.count
    }

    var body: some View {
        VStack(spacing: 0) {
            // Compact filter bar at top
            HStack(spacing: 8) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(TypeFilter.allCases) { filter in
                            Button {
                                vm.typeFilter = filter
                            } label: {
                                Text(filter.label)
                                    .font(.caption.weight(.medium))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4)
                                    .background(vm.typeFilter == filter ? Color.accentColor.opacity(0.18) : Color.secondary.opacity(0.1), in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                Spacer(minLength: 8)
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
                        .font(.caption)
                }
                .menuStyle(.borderlessButton)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
            .background(.bar)

            if vm.selectedItems.count > 1 {
                HStack(spacing: 12) {
                    Text("\(vm.selectedItems.count) selected").font(.caption.weight(.medium))
                    Spacer()
                    Button("Favorite") {
                        for i in vm.selectedItems { i.isFavorite = true }
                        try? modelContext.save()
                    }
                    .buttonStyle(.borderless)
                    Menu("Shelf") {
                        ForEach(shelves.sorted(by: { $0.name < $1.name })) { shelf in
                            Button(shelf.name) {
                                for i in vm.selectedItems {
                                    if !i.shelves.contains(where: { $0.id == shelf.id }) { i.shelves.append(shelf) }
                                }
                                try? modelContext.save()
                            }
                        }
                    }
                    Button("Trash", role: .destructive) {
                        for i in vm.selectedItems { i.isDeleted = true }
                        try? modelContext.save()
                        vm.selectedItems.removeAll()
                    }
                    .buttonStyle(.borderless)
                    Button("Clear") { vm.selectedItems.removeAll() }
                        .buttonStyle(.borderless)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(.regularMaterial)
            }

            Divider()

            if case .shelf(let id) = vm.selection, let shelf = shelves.first(where: { $0.id == id }) {
                HStack(spacing: 10) {
                    Image(systemName: shelf.icon)
                        .foregroundStyle(Color(hex: shelf.colorHex) ?? .accentColor)
                    Text(shelf.name).font(.title3.weight(.semibold))
                    if let desc = shelf.shelfDescription, !desc.isEmpty {
                        Text(desc).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text("\(displayed.count) items").font(.caption).foregroundStyle(.secondary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                Divider()
            }

            Group {
                if displayed.isEmpty {
                    ContentUnavailableView {
                        Label(emptyTitle, systemImage: emptySymbol)
                    } description: {
                        Text(emptyDescription)
                    } actions: {
                        Button("Add Item") { vm.showAddSheet = true }
                    }
                    .frame(maxHeight: .infinity)
                } else {
                    switch vm.viewMode {
                    case .grid, .gallery:
                        ScrollView {
                            LazyVGrid(columns: gridColumns, spacing: 10) {
                                ForEach(displayed) { item in
                                    ItemCardView(item: item, shelves: shelves, vm: vm, modelContext: modelContext)
                                }
                            }
                            .padding(12)
                        }
                    case .list:
                        List(displayed, selection: $vm.selectedItems) { item in
                            ItemRowView(item: item, shelves: shelves, vm: vm, modelContext: modelContext)
                                .tag(item)
                        }
                    }
                }
            }
        }
        .navigationTitle(sectionTitle)
        .navigationSubtitle("\(displayed.count) of \(totalCount) items")
        .onChange(of: vm.selectedItems) { _, new in
            if new.count == 1, let first = new.first {
                vm.selectedItem = first
                vm.showInspector = true
            } else if new.isEmpty {
                vm.selectedItem = nil
            }
        }
    }

    private var gridColumns: [GridItem] {
        let min: CGFloat = vm.viewMode == .gallery ? 220 : 200
        return [GridItem(.adaptive(minimum: min, maximum: 280), spacing: 10)]
    }

    private var sectionTitle: String {
        switch vm.selection {
        case .library: return "Library"
        case .recentlyAdded: return "Recently Added"
        case .favorites: return "Favorites"
        case .shelf(let id): return shelves.first(where: { $0.id == id })?.name ?? "Shelf"
        case .tag(let id): return tags.first(where: { $0.id == id })?.name ?? "Tag"
        case .smartShelf(let id): return smartShelves.first(where: { $0.id == id })?.name ?? "Smart Shelf"
        case .trash: return "Trash"
        case .board, .settings: return ""
        }
    }

    private var emptyTitle: String {
        if !vm.searchText.isEmpty { return "No Results" }
        switch vm.selection {
        case .library: return "Your Library is Empty"
        case .recentlyAdded: return "Nothing Added Recently"
        case .favorites: return "No Favorites Yet"
        case .shelf: return "This Shelf is Empty"
        case .tag: return "No Items with This Tag"
        case .smartShelf: return "No Matching Items"
        case .trash: return "Trash is Empty"
        default: return "No Items"
        }
    }
    private var emptySymbol: String {
        if !vm.searchText.isEmpty { return "magnifyingglass" }
        switch vm.selection {
        case .favorites: return "star"
        case .trash: return "trash"
        case .recentlyAdded: return "clock"
        default: return "tray"
        }
    }
    private var emptyDescription: String {
        if !vm.searchText.isEmpty { return "Try a different search term or filter." }
        switch vm.selection {
        case .library: return "Save links, notes, files and ideas to get started."
        case .favorites: return "Mark items as favorites to see them here."
        case .trash: return "Items you delete will appear here."
        case .recentlyAdded: return "Recently added items will appear here."
        default: return "Add items to this collection."
        }
    }
}
