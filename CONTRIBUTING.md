# Contributing to Shelf

Thank you for your interest in contributing to Shelf.

Shelf is an open-source project built around simplicity, privacy, local ownership, and a native Apple experience.

We welcome bug reports, thoughtful suggestions, documentation improvements, and code contributions.

Before contributing, please take a moment to understand the principles behind the project.

## Project Philosophy

Every contribution should respect the following principles:

### Local-first

Shelf stores user data locally. Contributions must not introduce mandatory cloud storage, remote databases, or automatic synchronization.

### Privacy-first

Avoid unnecessary data collection, tracking, analytics, or external dependencies.

### Native experience

Shelf is designed specifically for Apple platforms. Prefer native SwiftUI and system frameworks over web-based interfaces or unnecessary third-party UI libraries.

### Simplicity

Do not add complexity without a clear user benefit. Every feature should solve a real problem.

### Consistency

New features should follow existing architecture, naming conventions, visual patterns, and interaction behavior.

## Before You Start

Before opening a pull request:

1. Check existing issues to avoid duplicate work.
2. For significant changes, open an issue to discuss the idea first.
3. Make sure your proposed change fits the project's philosophy.
4. Keep contributions focused and reasonably scoped.

Small bug fixes and documentation improvements can be submitted directly.

## Development Environment

The project uses:

- Swift 6
- SwiftUI
- SwiftData
- Foundation
- AppKit for macOS-specific functionality
- Xcode

Use a recent version of Xcode compatible with the project's deployment target and Swift version.

## Code Guidelines

### Swift

- Follow modern Swift conventions.
- Prefer clear, descriptive names.
- Use strong typing.
- Avoid unnecessary force unwraps.
- Handle errors explicitly.
- Keep functions and types focused.
- Prefer native Apple frameworks when appropriate.

### Architecture

- Keep business logic separate from presentation.
- Avoid placing database operations directly inside complex views.
- Reuse existing services and components.
- Avoid unnecessary dependencies.
- Preserve clear boundaries between platform-specific and shared functionality.

### Data and Storage

- Keep user data local.
- Do not introduce automatic synchronization.
- Do not store large binary files directly in the database.
- Handle missing and inaccessible files safely.
- Consider migrations and backward compatibility when changing models.
- Never delete user content without an explicit user action.

## Interface Guidelines

Shelf should feel like a native macOS application.

When working on the interface:

- Prefer native SwiftUI components.
- Use SF Symbols.
- Respect system appearance settings.
- Maintain consistent spacing and typography.
- Support appropriate window resizing.
- Make keyboard and mouse interactions predictable.
- Use animations only when they improve feedback or understanding.

Avoid:

- Decorative gradients without functional purpose.
- Unnecessary visual effects.
- Generic web-style interfaces.
- Excessive Liquid Glass usage.
- Decorative images, thumbnails, or placeholder artwork.

## Pull Requests

A good pull request should:

1. Solve one clearly defined problem.
2. Explain what changed and why.
3. Include relevant screenshots for UI changes.
4. Include tests when appropriate.
5. Avoid unrelated modifications.
6. Build successfully before submission.

Please describe any known limitations or unfinished parts.

## Reporting Bugs

When reporting a bug, include:

- macOS version.
- Shelf version or commit.
- Steps to reproduce.
- Expected behavior.
- Actual behavior.
- Screenshots or logs, if relevant.

Do not attach private library data or personal documents.

## Feature Requests

Feature requests should explain:

- The problem being solved.
- Why existing functionality is insufficient.
- A proposed solution.
- Potential impact on privacy, performance, and simplicity.

Features that require mandatory cloud services or compromise local ownership are unlikely to fit the project.

## License

By submitting a contribution, you agree that your work may be distributed under the project's license.

Please review the repository's LICENSE file before contributing.

---

**Thank you for helping make Shelf better.**

\<p align="center">   \<strong>Shelf\</strong>\<br/>   Everything worth keeping. \</p>
