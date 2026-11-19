import SwiftUI
import SwiftData
import AppKit

struct ShelfEditorSheet: View {
    let shelf: LibraryShelf?
    let modelContext: ModelContext
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var icon = "books.vertical"
    @State private var color: Color = .blue
    @State private var showIconPicker = false
    @State private var showColorPicker = false

    private let presetColors: [Color] = [
        Color(red: 0.0, green: 0.48, blue: 1.0),
        Color(red: 0.35, green: 0.34, blue: 0.84),
        Color(red: 0.69, green: 0.32, blue: 0.87),
        Color(red: 1.0, green: 0.18, blue: 0.33),
        Color(red: 1.0, green: 0.23, blue: 0.19),
        Color(red: 1.0, green: 0.58, blue: 0.0),
        Color(red: 1.0, green: 0.8, blue: 0.0),
        Color(red: 0.2, green: 0.78, blue: 0.35),
        Color(red: 0.0, green: 0.78, blue: 0.75),
        Color(red: 0.19, green: 0.69, blue: 0.78),
        Color(red: 0.56, green: 0.56, blue: 0.58),
    ]

    var body: some View {
        VStack(spacing: 16) {
            Text(shelf == nil ? "New Shelf" : "Edit Shelf")
                .font(.title3.weight(.semibold))

            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(color.opacity(0.15))
                        .frame(width: 36, height: 36)
                    Image(systemName: icon)
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(color)
                }
                Text(name.isEmpty ? "Shelf Name" : name)
                    .font(.headline)
                    .foregroundStyle(name.isEmpty ? .secondary : .primary)
                Spacer()
            }
            .padding(10)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))

            Form {
                Section {
                    TextField("Shelf Name", text: $name)
                }
                Section("Icon") {
                    Button {
                        showIconPicker = true
                    } label: {
                        HStack {
                            Image(systemName: icon).foregroundStyle(color)
                            Text(icon).font(.caption).foregroundStyle(.secondary)
                            Spacer()
                            Text("Choose").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .buttonStyle(.plain)
                }
                Section("Color") {
                    HStack(spacing: 8) {
                        ForEach(presetColors, id: \.self) { c in
                            Button {
                                color = c
                            } label: {
                                Circle()
                                    .fill(c)
                                    .frame(width: 22, height: 22)
                                    .overlay(Circle().strokeBorder(.white, lineWidth: color == c ? 2 : 0))
                                    .overlay(Circle().strokeBorder(Color.primary.opacity(0.15), lineWidth: 0.5))
                            }
                            .buttonStyle(.plain)
                        }
                        Button {
                            showColorPicker = true
                        } label: {
                            Image(systemName: "plus.circle")
                                .font(.system(size: 20))
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                        .popover(isPresented: $showColorPicker) {
                            ColorPicker("Custom Color", selection: $color, supportsOpacity: false)
                                .padding()
                                .frame(width: 220)
                        }
                    }
                }
            }
            .formStyle(.grouped)

            HStack {
                Button("Cancel") { dismiss() }
                Spacer()
                Button(shelf == nil ? "Create" : "Save") { save() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(20)
        .frame(width: 460, height: 560)
        .sheet(isPresented: $showIconPicker) {
            IconPickerSheet(selectedIcon: $icon, accentColor: color, isPresented: $showIconPicker)
        }
        .onAppear {
            if let shelf {
                name = shelf.name
                icon = shelf.icon
                color = Color(hex: shelf.colorHex) ?? .blue
            }
        }
    }

    private func save() {
        let hex = hexFromColor(color)
        if let shelf {
            shelf.name = name
            shelf.icon = icon
            shelf.colorHex = hex
            shelf.dateModified = .now
        } else {
            let newShelf = LibraryShelf(name: name, icon: icon, colorHex: hex)
            modelContext.insert(newShelf)
        }
        try? modelContext.save()
        dismiss()
    }

    private func hexFromColor(_ color: Color) -> String {
        #if canImport(AppKit)
        let nsColor = NSColor(color)
        guard let c = nsColor.usingColorSpace(.sRGB) else { return "#007AFF" }
        let r = Int(round(c.redComponent * 255))
        let g = Int(round(c.greenComponent * 255))
        let b = Int(round(c.blueComponent * 255))
        return String(format: "#%02X%02X%02X", r, g, b)
        #else
        return "#007AFF"
        #endif
    }
}

struct IconPickerSheet: View {
    @Binding var selectedIcon: String
    let accentColor: Color
    @Binding var isPresented: Bool
    @State private var search = ""

    private let categories: [(String, [String])] = [
        ("General", ["books.vertical", "folder", "tray", "archivebox", "bookmark", "tag", "star", "heart", "flag", "bell", "gear", "house", "person", "person.2", "person.3"]),
        ("Design", ["paintbrush", "paintpalette", "pencil", "scribble", "ruler", "eyedropper", "wand.and.stars", "swatchpalette", "circle.hexagongrid", "square.on.circle"]),
        ("Development", ["chevron.left.forwardslash.chevron.right", "terminal", "cpu", "memorychip", "network", "server.rack", "doc.text", "curlybraces", "hammer", "wrench"]),
        ("Education", ["book", "book.closed", "graduationcap", "pencil.and.outline", "text.book.closed", "character.book.closed", "lightbulb", "brain", "questionmark.circle"]),
        ("Media", ["photo", "video", "music.note", "headphones", "film", "camera", "mic", "play.rectangle", "waveform", "speaker.wave.2"]),
        ("Personal", ["person.crop.circle", "calendar", "clock", "checkmark.circle", "note.text", "list.bullet", "cart", "bag", "creditcard", "location"]),
        ("Research", ["doc.text.magnifyingglass", "magnifyingglass", "globe", "chart.bar", "chart.line.uptrend.xyaxis", "number", "function", "atom", "leaf", "flask"]),
    ]

    private var filtered: [(String, [String])] {
        if search.isEmpty { return categories }
        return categories.compactMap { cat, symbols in
            let filteredSymbols = symbols.filter { $0.localizedCaseInsensitiveContains(search) || cat.localizedCaseInsensitiveContains(search) }
            return filteredSymbols.isEmpty ? nil : (cat, filteredSymbols)
        }
    }

    var body: some View {
        VStack(spacing: 12) {
            Text("Choose Icon").font(.headline)
            TextField("Search", text: $search)
                .textFieldStyle(.roundedBorder)
            ScrollView {
                ForEach(filtered, id: \.0) { category, symbols in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(category).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                        LazyVGrid(columns: Array(repeating: GridItem(.fixed(40), spacing: 8), count: 6), spacing: 8) {
                            ForEach(symbols, id: \.self) { symbol in
                                Button {
                                    selectedIcon = symbol
                                    isPresented = false
                                } label: {
                                    Image(systemName: symbol)
                                        .font(.system(size: 18))
                                        .frame(width: 36, height: 36)
                                        .background(selectedIcon == symbol ? accentColor.opacity(0.2) : Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
                                        .foregroundStyle(selectedIcon == symbol ? accentColor : .primary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .frame(height: 360)
            Button("Cancel") { isPresented = false }
        }
        .padding(16)
        .frame(width: 360)
    }
}
