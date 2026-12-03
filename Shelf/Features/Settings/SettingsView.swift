import SwiftUI
import SwiftData
import AppKit

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var items: [Item]
    @Query private var shelves: [LibraryShelf]
    @Query private var tags: [Tag]

    @AppStorage("defaultViewMode") private var defaultViewMode: String = ViewMode.grid.rawValue
    @AppStorage("defaultSortOption") private var defaultSortOption: String = SortOption.dateNewest.rawValue
    @AppStorage("appearance") private var appearance: String = "system"

    private var totalItems: Int { items.filter { !$0.isDeleted }.count }
    private var trashedItems: Int { items.filter { $0.isDeleted }.count }
    private var storageUsed: String {
        let fm = FileManager.default
        let base = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let root = base.appendingPathComponent("Shelf")
        var size: Int64 = 0
        if let enumerator = fm.enumerator(at: root, includingPropertiesForKeys: [.fileSizeKey]) {
            for case let url as URL in enumerator {
                if let v = try? url.resourceValues(forKeys: [.fileSizeKey]), let s = v.fileSize {
                    size += Int64(s)
                }
            }
        }
        return ByteCountFormatter.string(fromByteCount: size, countStyle: .file)
    }

    var body: some View {
        Form {
            Section("General") {
                Picker("Appearance", selection: $appearance) {
                    Text("System").tag("system")
                    Text("Light").tag("light")
                    Text("Dark").tag("dark")
                }
                Picker("Default View", selection: $defaultViewMode) {
                    ForEach(ViewMode.allCases) { mode in
                        Text(mode.rawValue.capitalized).tag(mode.rawValue)
                    }
                }
                Picker("Default Sorting", selection: $defaultSortOption) {
                    ForEach(SortOption.allCases) { opt in
                        Text(opt.label).tag(opt.rawValue)
                    }
                }
                Toggle("Launch at Login", isOn: .constant(false))
                    .disabled(true)
            }
            Section("Library") {
                LabeledContent("Total Items", value: "\(totalItems)")
                LabeledContent("Shelves", value: "\(shelves.count)")
                LabeledContent("Tags", value: "\(tags.count)")
                LabeledContent("In Trash", value: "\(trashedItems)")
                LabeledContent("Storage Used", value: storageUsed)
                LabeledContent("Storage Location") {
                    HStack(spacing: 6) {
                        Text("~/Library/Containers/.../Shelf")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        Button {
                            let path = (FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?.path ?? "") + "/Shelf"
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(path, forType: .string)
                        } label: {
                            Image(systemName: "doc.on.doc")
                        }
                        .buttonStyle(.borderless)
                    }
                }
            }
            Section("Data") {
                Button("Export Library...") { ExportImportService.export(context: modelContext) }
                Button("Import Library...") { ExportImportService.importLibrary(context: modelContext) }
                Button("Empty Trash", role: .destructive) {
                    for item in items where item.isDeleted {
                        for att in item.attachments {
                            FileStorageService.shared.deleteFile(named: att.filename, in: FileStorageService.shared.attachmentsURL)
                        }
                        if let p = item.previewImageFilename {
                            FileStorageService.shared.deleteFile(named: p, in: FileStorageService.shared.previewsURL)
                        }
                        modelContext.delete(item)
                    }
                    try? modelContext.save()
                }
            }
            Section("About") {
                LabeledContent("App", value: "Shelf")
                LabeledContent("Version", value: "1.0")
                LabeledContent("License", value: "MIT")
                Text("A personal library for everything you want to keep.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Settings")
    }
}
