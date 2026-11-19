import SwiftUI
import SwiftData
import AppKit

struct ItemCardView: View {
    let item: Item
    let shelves: [LibraryShelf]
    @Bindable var vm: LibraryViewModel
    let modelContext: ModelContext
    @State private var isHovered = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.accentColor.opacity(0.12))
                        .frame(width: 36, height: 36)
                    Image(systemName: item.type.symbol)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(Color.accentColor)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.title)
                        .font(.headline)
                        .lineLimit(2)
                    Text(item.type.displayName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if item.isFavorite {
                    Image(systemName: "star.fill")
                        .font(.caption)
                        .foregroundStyle(.yellow)
                }
            }

            if let desc = item.itemDescription, !desc.isEmpty {
                Text(desc)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
            } else if let note = item.note, !note.isEmpty {
                Text(note)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
            }

            if let url = item.sourceURL, !url.isEmpty, item.type == .link || item.type == .article {
                Text(domainText(url))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
            }

            if !item.tags.isEmpty {
                HStack(spacing: 4) {
                    ForEach(item.tags.prefix(3)) { tag in
                        Text(tag.name)
                            .font(.caption2)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.secondary.opacity(0.12), in: Capsule())
                    }
                }
            }

            HStack {
                Text(item.dateAdded, style: .date)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                Spacer()
                if !item.shelves.isEmpty {
                    Text(item.shelves.map { $0.name }.joined(separator: ", "))
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }
            }
        }
        .padding(12)
        .background(isHovered ? Color.accentColor.opacity(0.06) : Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(vm.selectedItem?.id == item.id ? Color.accentColor : Color.secondary.opacity(0.25), lineWidth: vm.selectedItem?.id == item.id ? 1.5 : 0.5))
        .contentShape(Rectangle())
        .draggable(item.id.uuidString)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.12)) { isHovered = hovering }
        }
        .onTapGesture {
            vm.selectedItem = item
            vm.showInspector = true
        }
        .contextMenu { itemContextMenu }
    }

    private func domainText(_ url: String) -> String {
        URL(string: url)?.host ?? url
    }

    @ViewBuilder
    private var itemContextMenu: some View {
        Button(item.isFavorite ? "Remove from Favorites" : "Add to Favorites") {
            item.isFavorite.toggle()
            item.dateModified = .now
            try? modelContext.save()
        }
        Menu("Add to Shelf") {
            ForEach(shelves.sorted(by: { $0.name < $1.name })) { shelf in
                Button(shelf.name) {
                    if !item.shelves.contains(where: { $0.id == shelf.id }) {
                        item.shelves.append(shelf)
                        try? modelContext.save()
                    }
                }
            }
            if shelves.isEmpty {
                Text("No shelves")
            }
        }
        Button("Delete", role: .destructive) {
            item.isDeleted = true
            item.dateModified = .now
            try? modelContext.save()
        }
    }
}
