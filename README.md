# Shelf

### Everything worth keeping.

**A personal, local-first library for everything you want to keep.**

Shelf is a native macOS application for collecting, organizing, and revisiting the digital things that matter to you.

Save links, documents, files, notes, and other resources in one thoughtfully designed space. Organize them into shelves, connect related items, and build your own personal library.

No accounts. No cloud dependencies. No unnecessary complexity.

Just your library, stored locally on your device.

---

## Philosophy

The internet is full of things worth keeping: articles, references, documents, ideas, inspiration, and useful resources.

Yet they often end up scattered across bookmarks, folders, notes, browser tabs, and different applications.

Shelf brings them together.

Our philosophy is built around three principles:

- **Local-first:** Your library lives on your device. You remain in control of your data.
- **Privacy-first:** No mandatory accounts, cloud storage, or automatic synchronization.
- **Native experience:** Designed for Apple platforms, with a familiar interface and native interactions.

Shelf is not another place to store everything randomly. It is a place to keep things intentionally.

## Features

Shelf is actively evolving. Some features described below are part of the development roadmap and may not yet be available.

### Library

A central place for everything you save.

- Organize different types of digital content.
- Browse your collection in Grid or List view.
- Filter and sort saved items.
- Search across your library.
- Mark important items as favorites.

### Shelves

Create collections around your interests, projects, and ideas.

- Create custom shelves.
- Choose custom colors and SF Symbols.
- Organize one item across multiple shelves.
- Keep your library structured without duplicating content.

### Items

Every saved resource has its own details.

- Store descriptions and personal notes.
- Add tags and attachments.
- Keep useful metadata alongside original content.
- Organize and revisit saved resources.

### Local Storage

Your data belongs to you.

- Local database and file storage.
- No mandatory accounts.
- No proprietary backend.
- No automatic synchronization.
- Manual export and import.

### Native macOS Experience

Designed to feel at home on your Mac.

- Built with SwiftUI.
- Native macOS controls and interactions.
- SF Symbols.
- Light and Dark appearance.
- Thoughtful keyboard and mouse interactions.

## Design

Shelf follows Apple's design principles: clarity, consistency, and functionality.

The interface is intentionally minimal. Instead of decorative thumbnails and unnecessary visual elements, Shelf focuses on typography, metadata, symbols, and structured information.

Every element should have a purpose.

## Technology

| Technology | Purpose |
|---|---|
| Swift 6 | Programming language |
| SwiftUI | User interface |
| SwiftData | Local persistence |
| Foundation | Core functionality |
| AppKit | macOS integration |
| FileManager | Local file management |
| URLSession | Web metadata retrieval |

## Privacy

Your library should remain yours.

Shelf is designed around local-first storage.

- Saved items are stored locally.
- No account registration is required.
- No proprietary backend is required.
- No automatic device synchronization.
- You control when and how your data is exported.

Internet access may be used to retrieve metadata from saved links. This does not mean your library is stored in the cloud.

## Roadmap

Shelf is being developed incrementally.

See [ROADMAP.md](ROADMAP.md) for planned improvements and future platform support.

## Getting Started

Shelf is currently under development.

### Requirements

- macOS
- Xcode with Swift 6 support

### Build

Clone the repository:

```bash
git clone https://github.com/plex-droid/Shelf.git
```

Open the `.xcodeproj` file in Xcode, select the Shelf scheme, and build the application.

The repository URL should be updated if the project is published under a different name or account.

## Project Structure

The project follows a modular architecture.

```text
Shelf/
├── App/
├── Core/
│   ├── Models/
│   ├── Database/
│   ├── Storage/
│   ├── Search/
│   ├── Metadata/
│   └── Domain/
├── Features/
│   ├── Library/
│   ├── Shelves/
│   ├── Items/
│   ├── Search/
│   ├── Favorites/
│   ├── RecentlyAdded/
│   ├── Trash/
│   ├── QuickSave/
│   └── Settings/
├── Platform/
│   └── macOS/
├── Resources/
└── Tests/
```

The actual structure may evolve as development progresses.

## Contributing

Contributions, suggestions, and bug reports are welcome.

Before making significant changes, please read [CONTRIBUTING.md](CONTRIBUTING.md).

## License

Shelf is intended to be distributed under the MIT License.

See [LICENSE](LICENSE) for the applicable terms once the license file has been added.

---

<p align="center">
  <strong>Shelf</strong><br/>
  Everything worth keeping.
</p>