# SampleProject SwiftUI Architecture

A training-grade SwiftUI app that demonstrates pragmatic architecture patterns for a todo list synced with [JSONPlaceholder](https://jsonplaceholder.typicode.com/) and backed by offline storage. The code emphasizes testable layers, dependency injection, and instrumentation you can reuse in real codebases.

## Highlights

- **Feature-first organization** – top-level folders mirror the app structure (`App`, `Core`, `Data`, `Features`, `Shared`).
- **Dependency Injection & Environment** – `AppContainer` wires repositories, persistence, preferences, and logging into a single `AppEnvironment` accessible via `@Environment(\.appEnvironment)`.
- **State Management** – a single `AppState` observable holds all cross-screen state; view models subscribe via Combine.
- **Networking** – `TodoAPI` talks to JSONPlaceholder with pagination (`_start`, `_limit`) and logs every request.
- **Persistence** – `FileTodoDatabase` persists todos to disk so the app boots instantly offline.
- **Repository Layer** – `DefaultTodoRepository` merges remote/local data, tracks dirty items, and exposes CRUD.
- **Debugging Tools** – toggle-able overlay shows live logs, sync status, and counts.

## Getting Started

1. `xcodebuild -project SampleProject.xcodeproj -scheme SampleProject -destination 'platform=iOS Simulator,name=iPhone 17' build`
2. Run the project in Xcode 15+ (targets iOS 17/18 SDK).
3. Go to **Settings → Debugging** to enable the overlay while testing sync.

> JSONPlaceholder is read-only, but the API echoes creates/updates/deletes, so we treat responses as canonical and keep local metadata to reconcile later.

## Architecture Overview

```
SampleProject/
├─ App/                # RootView & app entry point
├─ Core/               # Container, environment, state, logging
├─ Data/
│  ├─ Models/          # Todo model + metadata
│  ├─ Networking/      # TodoAPI, NetworkError definitions
│  ├─ Persistence/     # User preferences + file database
│  └─ Repositories/    # DefaultTodoRepository
├─ Features/
│  └─ Todos/
│     ├─ List/         # List view + view model (pagination, filtering)
│     ├─ Detail/       # Detail drill-down
│     ├─ Editor/       # Create/edit sheet w/ validation
│     └─ Stats/        # Simple analytics cards
└─ Shared/             # Debug overlay, shared UI components
```

## Key Flows

### Sync / Pagination
- `TodoListViewModel.load()` → `repository.loadCachedTodos()` for instant UI.
- Pull-to-refresh or launch → `repository.refreshTodos(limit:)` to fetch the first page (`_start=0`).
- Scrolling near the bottom triggers `loadMoreIfNeeded`, which requests the next page via `_start` offset and merges it into state while deduping remote IDs.

### CRUD
- Create/update/delete actions optimistically update `AppState` & disk, mark `metadata.isDirty`, then call the remote API. Responses clear the dirty flag and stamp `lastSyncedAt`.
- `pendingOperations` increments/decrements around remote calls so UX can show spinners or block destructive actions.

## Debugging Tips
- Enable the overlay to watch `.network`, `.persistence`, `.state`, `.error`, `.debug` logs.
- Check `AppState.lastErrorMessage` (surface on list screen footer) for failed syncs.
- Since JSONPlaceholder returns fake IDs, the repo’s merge strategy treats server responses as authoritative but preserves local `UUID` identifiers.

## Extending
- Add unit tests for `DefaultTodoRepository` merge logic and view-model pagination.
- Swap `TodoAPI` for a real backend by conforming to the same protocol.
- Implement background refresh by calling `TodoRepository.refreshTodos` on app foreground notifications.

## License
MIT (or match your org template). Build responsibly 🤘
