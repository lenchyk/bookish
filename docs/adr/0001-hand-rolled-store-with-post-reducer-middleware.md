# Hand-rolled Redux store with post-reducer middleware

The app moves from per-screen MVVM view models to a single Redux-style store holding the whole `AppState`. We write the store ourselves (an `@MainActor @Observable` class, no dependencies) instead of adopting The Composable Architecture, because the app is small and the existing `Redux/State` types and `@Observable` usage already fit a minimal store. Side effects live in feature middleware (e.g. `BookListMiddleware`) that runs after the reducer and calls the existing `BooksApplicationService` unchanged, so reducers stay pure and the application service is not rewritten.

## Considered Options

- **The Composable Architecture**: ready-made reducers, effects and test store, rejected for the dependency weight and lock-in relative to the app's size.
- **Reducers returning effects** (`(inout State, Action) -> [Effect]`): makes effects visible in reducer tests, rejected in favour of middleware so effect code stays grouped per feature next to the service it calls.
