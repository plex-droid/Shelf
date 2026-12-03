import SwiftUI
import SwiftData
import AppKit

struct KeyboardShortcutsView: View {
    @Bindable var vm: LibraryViewModel
    let modelContext: ModelContext

    var body: some View {
        // Hidden buttons for keyboard shortcuts
        Group {
            Button("") { vm.addType = .note; vm.showAddSheet = true }
                .keyboardShortcut("n", modifiers: .command)
            Button("") { vm.showNewShelfSheet = true }
                .keyboardShortcut("n", modifiers: [.command, .shift])
            Button("") { /* focus search */ }
                .keyboardShortcut("f", modifiers: .command)
            Button("") { vm.showInspector.toggle() }
                .keyboardShortcut("i", modifiers: .command)
            Button("") { vm.selection = .library }
                .keyboardShortcut("1", modifiers: .command)
            Button("") { vm.selection = .recentlyAdded }
                .keyboardShortcut("2", modifiers: .command)
            Button("") { vm.selection = .favorites }
                .keyboardShortcut("3", modifiers: .command)
            Button("") {
                if let item = vm.selectedItem, !item.isDeleted {
                    item.isDeleted = true
                    try? modelContext.save()
                    vm.selectedItem = nil
                }
            }
                .keyboardShortcut(.delete, modifiers: [])
            Button("") {
                if let item = vm.selectedItem {
                    if let att = item.attachments.first {
                        let fileURL = FileStorageService.shared.url(forAttachmentFilename: att.filename)
                        if FileStorageService.shared.fileExists(at: fileURL) {
                            NSWorkspace.shared.open(fileURL)
                            return
                        }
                    }
                    if let url = item.sourceURL, let u = URL(string: url) {
                        NSWorkspace.shared.open(u)
                    }
                }
            }
                .keyboardShortcut(.return, modifiers: .command)
        }
        .opacity(0)
        .frame(width: 0, height: 0)
    }
}
