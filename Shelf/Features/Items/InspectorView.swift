import SwiftUI
import AppKit
import SwiftData

struct InspectorView: View {
    let item: Item?
    let shelves: [LibraryShelf]
    let tags: [Tag]
    let modelContext: ModelContext

    @State private var newTagName = ""
    @State private var showAddTag = false

    var body: some View {
        if let item {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // Type badge
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 10)
                                .fill(Color.accentColor.opacity(0.12))
                                .frame(width: 48, height: 48)
                            Image(systemName: item.type.symbol)
                                .font(.system(size: 22, weight: .medium))
                                .foregroundStyle(Color.accentColor)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.type.displayName).font(.headline)
                            Text(item.dateAdded, style: .date).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                    }

                    // Title
                    TextField("Title", text: Binding(
                        get: { item.title },
                        set: { item.title = $0; item.dateModified = .now }
                    ))
                    .font(.title3.weight(.semibold))
                    .textFieldStyle(.plain)

                    // Type
                    HStack {
                        Image(systemName: item.type.symbol)
                        Text(item.type.displayName)
                        Spacer()
                        Toggle("Favorite", isOn: Binding(
                            get: { item.isFavorite },
                            set: { item.isFavorite = $0; item.dateModified = .now; try? modelContext.save() }
                        ))
                        .toggleStyle(.button)
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)

                    if let url = item.sourceURL, !url.isEmpty {
                        HStack {
                            Link(destination: URL(string: url) ?? URL(string: "https://example.com")!) {
                                Label("Open Link", systemImage: "arrow.up.right.square")
                                    .font(.caption)
                            }
                            Button {
                                NSPasteboard.general.clearContents()
                                NSPasteboard.general.setString(url, forType: .string)
                            } label: {
                                Label("Copy", systemImage: "doc.on.doc")
                                    .font(.caption)
                            }
                            .buttonStyle(.borderless)
                        }
                        Text(url)
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                            .textSelection(.enabled)
                            .lineLimit(2)
                    }

                    Divider()

                    // Note
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Note").font(.headline)
                        TextEditor(text: Binding(
                            get: { item.note ?? "" },
                            set: { item.note = $0; item.dateModified = .now }
                        ))
                        .font(.body)
                        .frame(minHeight: 80)
                        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(.quaternary))
                    }

                    // Description
                    if let desc = item.itemDescription, !desc.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Description").font(.headline)
                            Text(desc).font(.body).foregroundStyle(.secondary)
                        }
                    }

                    // Quote
                    if item.type == .quote {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Quote").font(.headline)
                            TextEditor(text: Binding(
                                get: { item.quoteText ?? "" },
                                set: { item.quoteText = $0; item.dateModified = .now }
                            ))
                            .frame(minHeight: 60)
                            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(.quaternary))
                            TextField("Author", text: Binding(
                                get: { item.quoteAuthor ?? "" },
                                set: { item.quoteAuthor = $0 }
                            ))
                            .textFieldStyle(.roundedBorder)
                        }
                    }

                    // Place
                    if item.type == .place {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Place").font(.headline)
                            TextField("Name", text: Binding(
                                get: { item.placeName ?? "" },
                                set: { item.placeName = $0 }
                            ))
                            .textFieldStyle(.roundedBorder)
                        }
                    }

                    Divider()

                    // Tags
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Tags").font(.headline)
                            Spacer()
                            Button { showAddTag.toggle() } label: { Image(systemName: "plus") }
                                .buttonStyle(.borderless)
                        }
                        FlowLayout(spacing: 6) {
                            ForEach(item.tags) { tag in
                                HStack(spacing: 4) {
                                    Text(tag.name).font(.caption)
                                    Button {
                                        item.tags.removeAll { $0.id == tag.id }
                                        try? modelContext.save()
                                    } label: {
                                        Image(systemName: "xmark").font(.caption2)
                                    }
                                    .buttonStyle(.borderless)
                                }
                                .padding(.horizontal, 8).padding(.vertical, 3)
                                .background(Color.accentColor.opacity(0.15), in: Capsule())
                            }
                        }
                        if showAddTag {
                            HStack {
                                TextField("Tag name", text: $newTagName)
                                    .textFieldStyle(.roundedBorder)
                                Button("Add") {
                                    let name = newTagName.trimmingCharacters(in: .whitespaces)
                                    guard !name.isEmpty else { return }
                                    let tag: Tag
                                    if let existing = tags.first(where: { $0.name.lowercased() == name.lowercased() }) {
                                        tag = existing
                                    } else {
                                        tag = Tag(name: name)
                                        modelContext.insert(tag)
                                    }
                                    if !item.tags.contains(where: { $0.id == tag.id }) {
                                        item.tags.append(tag)
                                    }
                                    newTagName = ""
                                    showAddTag = false
                                    try? modelContext.save()
                                }
                                .buttonStyle(.borderless)
                            }
                        }
                    }

                    // Shelves
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Shelves").font(.headline)
                        ForEach(shelves.sorted(by: { $0.name < $1.name })) { shelf in
                            Toggle(isOn: Binding(
                                get: { item.shelves.contains(where: { $0.id == shelf.id }) },
                                set: { on in
                                    if on {
                                        if !item.shelves.contains(where: { $0.id == shelf.id }) { item.shelves.append(shelf) }
                                    } else {
                                        item.shelves.removeAll { $0.id == shelf.id }
                                    }
                                    try? modelContext.save()
                                }
                            )) {
                                Label(shelf.name, systemImage: shelf.icon)
                            }
                            .toggleStyle(.checkbox)
                        }
                    }

                    Divider()

                    // Metadata
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Metadata").font(.headline)
                        metaRow("Type", item.type.displayName)
                        metaRow("Added", item.dateAdded.formatted(date: .abbreviated, time: .shortened))
                        metaRow("Modified", item.dateModified.formatted(date: .abbreviated, time: .shortened))
                        if let domain = item.domain { metaRow("Domain", domain) }
                        if let size = item.fileSize { metaRow("Size", ByteCountFormatter.string(fromByteCount: size, countStyle: .file)) }
                        if let url = item.sourceURL { metaRow("Source", url) }
                    }
                    .font(.caption)

                    // Attachments
                    if !item.attachments.isEmpty {
                        Divider()
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Attachments").font(.headline)
                            ForEach(item.attachments) { att in
                                HStack {
                                    Image(systemName: "paperclip")
                                    Text(att.originalName ?? att.filename).lineLimit(1)
                                    Spacer()
                                    Button {
                                        let url = FileStorageService.shared.url(forAttachmentFilename: att.filename)
                                        NSWorkspace.shared.open(url)
                                    } label: { Image(systemName: "arrow.up.right.square") }
                                    .buttonStyle(.borderless)
                                }
                                .font(.caption)
                            }
                        }
                    }

                    Divider()
                    HStack {
                        if item.isDeleted {
                            Button("Restore") {
                                item.isDeleted = false
                                try? modelContext.save()
                            }
                            Button("Delete Permanently", role: .destructive) {
                                // delete attachments files
                                for att in item.attachments {
                                    FileStorageService.shared.deleteFile(named: att.filename, in: FileStorageService.shared.attachmentsURL)
                                }
                                if let p = item.previewImageFilename {
                                    FileStorageService.shared.deleteFile(named: p, in: FileStorageService.shared.previewsURL)
                                }
                                modelContext.delete(item)
                                try? modelContext.save()
                            }
                        } else {
                            Button("Move to Trash", role: .destructive) {
                                item.isDeleted = true
                                try? modelContext.save()
                            }
                        }
                    }
                }
                .padding(16)
            }
        } else {
            ContentUnavailableView("No Selection", systemImage: "sidebar.right", description: Text("Select an item to see details."))
        }
    }

    @ViewBuilder
    private func previewImage(_ item: Item) -> some View {
        if let filename = item.previewImageFilename {
            let url = FileStorageService.shared.url(forPreviewFilename: filename)
            if let nsImage = NSImage(contentsOf: url) {
                Image(nsImage: nsImage).resizable().aspectRatio(contentMode: .fill)
            } else {
                typeIcon(item)
            }
        } else if let first = item.attachments.first, isImage(first) {
            let url = FileStorageService.shared.url(forAttachmentFilename: first.filename)
            if let nsImage = NSImage(contentsOf: url) {
                Image(nsImage: nsImage).resizable().aspectRatio(contentMode: .fill)
            } else {
                typeIcon(item)
            }
        } else {
            typeIcon(item)
        }
    }

    private func typeIcon(_ item: Item) -> some View {
        ZStack {
            Color.secondary.opacity(0.1)
            Image(systemName: item.type.symbol).font(.system(size: 48)).foregroundStyle(.secondary)
        }
    }

    private func isImage(_ att: Attachment) -> Bool {
        let ext = (att.originalName ?? att.filename).lowercased()
        return ["jpg","jpeg","png","gif","heic","webp","tiff","bmp"].contains { ext.hasSuffix($0) }
    }

    private func metaRow(_ key: String, _ value: String) -> some View {
        HStack(alignment: .top) {
            Text(key).foregroundStyle(.secondary).frame(width: 80, alignment: .leading)
            Text(value).textSelection(.enabled)
            Spacer()
        }
    }
}

// Simple flow layout
struct FlowLayout: Layout {
    var spacing: CGFloat = 6
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 0
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        for sub in subviews {
            let size = sub.sizeThatFits(.unspecified)
            if x + size.width > width, x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: width, height: y + rowHeight)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0
        for sub in subviews {
            let size = sub.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX, x > bounds.minX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            sub.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}
