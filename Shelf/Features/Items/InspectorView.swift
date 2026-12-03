import SwiftUI
import AppKit
import SwiftData
import PDFKit
import UniformTypeIdentifiers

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
                        if let pages = item.pageCount { metaRow("Pages", "\(pages)") }
                        if let mime = item.mimeType { metaRow("Format", mime) }
                        if let path = item.originalFilePath { metaRow("Original", path) }
                        if let url = item.sourceURL { metaRow("Source", url) }
                    }
                    .font(.caption)

                    // Attachments / Files
                    if !item.attachments.isEmpty {
                        Divider()
                        VStack(alignment: .leading, spacing: 6) {
                            Text(item.type == .pdf ? "PDF File" : "Files").font(.headline)
                            ForEach(item.attachments) { att in
                                let fileURL = FileStorageService.shared.url(forAttachmentFilename: att.filename)
                                let exists = FileStorageService.shared.fileExists(at: fileURL)
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack(spacing: 8) {
                                        Image(systemName: iconForAttachment(att))
                                            .foregroundStyle(exists ? Color.accentColor : .secondary)
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(att.originalName ?? att.filename)
                                                .lineLimit(1)
                                            Text(attachmentMeta(att))
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        Button {
                                            if exists { NSWorkspace.shared.open(fileURL) }
                                        } label: { Image(systemName: "arrow.up.right.square") }
                                        .buttonStyle(.borderless)
                                        .disabled(!exists)
                                        .help("Open")
                                        Button {
                                            if exists { NSWorkspace.shared.activateFileViewerSelecting([fileURL]) }
                                        } label: { Image(systemName: "folder") }
                                        .buttonStyle(.borderless)
                                        .disabled(!exists)
                                        .help("Reveal in Finder")
                                    }
                                    if !exists {
                                        Text("File unavailable")
                                            .font(.caption2)
                                            .foregroundStyle(.orange)
                                    }
                                }
                                .font(.caption)
                            }
                        }
                    }

                    if item.type == .pdf, let att = item.attachments.first {
                        let fileURL = FileStorageService.shared.url(forAttachmentFilename: att.filename)
                        Divider()
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Preview").font(.headline)
                            if FileStorageService.shared.fileExists(at: fileURL) {
                                if PDFDocument(url: fileURL) != nil {
                                    PDFKitView(url: fileURL)
                                        .frame(minHeight: 220, maxHeight: 320)
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(.quaternary))
                                } else {
                                    Label("Unable to preview this PDF.", systemImage: "exclamationmark.triangle")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            } else {
                                Label("PDF file is unavailable.", systemImage: "exclamationmark.triangle")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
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

    private func metaRow(_ key: String, _ value: String) -> some View {
        HStack(alignment: .top) {
            Text(key).foregroundStyle(.secondary).frame(width: 80, alignment: .leading)
            Text(value).textSelection(.enabled)
            Spacer()
        }
    }

    private func iconForAttachment(_ att: Attachment) -> String {
        let ext = (att.originalName ?? att.filename).split(separator: ".").last?.lowercased() ?? ""
        if let ut = UTType(filenameExtension: ext) {
            if ut.conforms(to: .pdf) { return "doc.richtext" }
            if ut.conforms(to: .image) { return "photo" }
            if ut.conforms(to: .movie) || ut.conforms(to: .video) { return "play.rectangle" }
            if ut.conforms(to: .audio) { return "music.note" }
            if ut.conforms(to: .text) { return "doc.text" }
        }
        return "paperclip"
    }

    private func attachmentMeta(_ att: Attachment) -> String {
        var parts: [String] = []
        if att.fileSize > 0 {
            parts.append(ByteCountFormatter.string(fromByteCount: att.fileSize, countStyle: .file))
        }
        if let mime = att.mimeType, !mime.isEmpty {
            parts.append(mime)
        } else if let ext = att.originalName?.split(separator: ".").last, !ext.isEmpty {
            parts.append(String(ext).uppercased())
        }
        return parts.joined(separator: " · ")
    }
}

struct PDFKitView: NSViewRepresentable {
    let url: URL

    func makeNSView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.displayDirection = .vertical
        view.backgroundColor = .clear
        view.document = PDFDocument(url: url)
        return view
    }

    func updateNSView(_ nsView: PDFView, context: Context) {
        if nsView.document?.documentURL != url {
            nsView.document = PDFDocument(url: url)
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
