import SwiftUI
import SwiftData
import AppKit

struct BoardView: View {
    let board: Board
    let items: [Item]
    let modelContext: ModelContext

    @State private var showAddItem = false

    private var boardItems: [Item] {
        items.filter { !$0.isDeleted }
    }

    private var itemByID: [UUID: Item] {
        var map: [UUID: Item] = [:]
        for item in items where !item.isDeleted {
            map[item.id] = item
        }
        return map
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(board.name).font(.title2.weight(.semibold))
                Spacer()
                Button("Add Item") { showAddItem = true }
            }
            .padding(16)
            Divider()
            ZStack(alignment: .topLeading) {
                Color.secondary.opacity(0.04)
                ForEach(board.elements) { element in
                    if let item = itemByID[element.itemID] {
                        BoardCard(element: element, item: item)
                            .position(x: element.positionX + 110, y: element.positionY + 40)
                            .gesture(
                                DragGesture()
                                    .onChanged { value in
                                        element.positionX = value.location.x - 110
                                        element.positionY = value.location.y - 40
                                    }
                                    .onEnded { _ in
                                        try? modelContext.save()
                                    }
                            )
                            .contextMenu {
                                Button("Remove from Board", role: .destructive) {
                                    modelContext.delete(element)
                                    try? modelContext.save()
                                }
                            }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .sheet(isPresented: $showAddItem) {
            AddBoardItemSheet(board: board, items: boardItems, modelContext: modelContext, isPresented: $showAddItem)
        }
    }
}

struct BoardCard: View {
    let element: BoardElement
    let item: Item

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: item.type.symbol)
                    .font(.caption)
                    .foregroundStyle(Color.accentColor)
                Text(item.type.displayName)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Text(item.title)
                .font(.caption.weight(.medium))
                .lineLimit(3)
            if let note = item.note, !note.isEmpty {
                Text(note)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(10)
        .frame(width: 220, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(.quaternary, lineWidth: 0.5))
    }
}

struct AddBoardItemSheet: View {
    let board: Board
    let items: [Item]
    let modelContext: ModelContext
    @Binding var isPresented: Bool

    var body: some View {
        VStack(spacing: 12) {
            Text("Add Item to Board").font(.headline)
            List(items) { item in
                Button {
                    let existing = board.elements.contains(where: { $0.itemID == item.id })
                    if !existing {
                        let el = BoardElement(itemID: item.id, x: Double(board.elements.count * 20), y: Double(board.elements.count * 20))
                        el.board = board
                        board.elements.append(el)
                        modelContext.insert(el)
                        try? modelContext.save()
                    }
                    isPresented = false
                } label: {
                    HStack {
                        Image(systemName: item.type.symbol)
                        Text(item.title)
                        Spacer()
                    }
                }
                .buttonStyle(.plain)
            }
            Button("Cancel") { isPresented = false }
        }
        .padding(16)
        .frame(width: 360, height: 420)
    }
}
