import SwiftUI
import SwiftData
import AppKit

struct ItemRowView: View {
    let item: Item
    let shelves: [LibraryShelf]
    @Bindable var vm: LibraryViewModel
    let modelContext: ModelContext

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.accentColor.opacity(0.12))
                    .frame(width: 32, height: 32)
                Image(systemName: item.type.symbol)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Color.accentColor)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title).font(.body).lineLimit(1)
                HStack(spacing: 8) {
                    Text(item.type.displayName).font(.caption).foregroundStyle(.secondary)
                    if let domain = item.domain {
                        Text(domain).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }
                    if !item.tags.isEmpty {
                        Text(item.tags.map { $0.name }.joined(separator: ", "))
                            .font(.caption).foregroundStyle(.tertiary).lineLimit(1)
                    }
                }
            }
            Spacer()
            if item.isFavorite {
                Image(systemName: "star.fill").foregroundStyle(.yellow).font(.caption)
            }
            Text(item.dateAdded, style: .date).font(.caption).foregroundStyle(.secondary)
        }
        .contentShape(Rectangle())
        .draggable(item.id.uuidString)
        .onTapGesture {
            vm.selectedItem = item
            vm.showInspector = true
        }
        .contextMenu {
            Button(item.isFavorite ? "Remove from Favorites" : "Add to Favorites") {
                item.isFavorite.toggle()
                try? modelContext.save()
            }
            Button("Delete", role: .destructive) {
                item.isDeleted = true
                try? modelContext.save()
            }
        }
    }
}
