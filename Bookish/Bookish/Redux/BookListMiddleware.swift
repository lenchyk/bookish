//
//  BookListMiddleware.swift
//  Bookish
//

import Foundation

@MainActor
final class BookListMiddleware: Middleware {
  static let searchDebounce: Duration = .milliseconds(300)

  private let service: BooksApplicationService
  private let sleep: (Duration) async throws -> Void
  private var inFlight: Task<Void, Never>?

  init(
    service: BooksApplicationService,
    sleep: @escaping (Duration) async throws -> Void = { try await Task.sleep(for: $0) }
  ) {
    self.service = service
    self.sleep = sleep
  }

  func handle(
    _ action: Action,
    _ state: AppState,
    previous: AppState,
    dispatch: @escaping @MainActor (Action) -> Task<Void, Never>
  ) -> Task<Void, Never>? {
    switch action {
    case .booksList(.refresh):
      if let query = state.searchModeQuery {
        return search(query, debounced: false, dispatch: dispatch)
      }
      return load(page: 1, dispatch: dispatch)
    case .booksList(.loadNextPage):
      guard state.booksList != previous.booksList,
            case .loading(let showing?) = state.booksList,
            let page = showing.nextPage
      else { return nil }
      return load(page: page, dispatch: dispatch)
    case .booksList(.queryChanged):
      guard state.searchModeQuery != previous.searchModeQuery else { return nil }
      if let query = state.searchModeQuery {
        return search(query, debounced: true, dispatch: dispatch)
      }
      return load(page: 1, dispatch: dispatch)
    default:
      return nil
    }
  }

  private func load(
    page: Int,
    dispatch: @escaping @MainActor (Action) -> Task<Void, Never>
  ) -> Task<Void, Never> {
    replaceInFlight {
      do {
        let response = try await self.service.getBooks(page: page)
        guard !Task.isCancelled else { return }
        await dispatch(
          .booksList(
            .pageLoaded(books: response.data, page: response.page, hasMore: response.hasMore)
          )
        ).value
      } catch {
        guard !Task.isCancelled, !(error is CancellationError) else { return }
        await dispatch(.booksList(.failed(error.localizedDescription))).value
      }
    }
  }

  private func search(
    _ query: String,
    debounced: Bool,
    dispatch: @escaping @MainActor (Action) -> Task<Void, Never>
  ) -> Task<Void, Never> {
    replaceInFlight {
      do {
        if debounced {
          try await self.sleep(Self.searchDebounce)
          try Task.checkCancellation()
        }
        let books = try await self.service.search(query: query)
        guard !Task.isCancelled else { return }
        await dispatch(.booksList(.searchLoaded(query: query, books: books))).value
      } catch {
        guard !Task.isCancelled, !(error is CancellationError) else { return }
        await dispatch(
          .booksList(.searchFailed(query: query, message: error.localizedDescription))
        ).value
      }
    }
  }

  private func replaceInFlight(
    _ operation: @escaping @MainActor () async -> Void
  ) -> Task<Void, Never> {
    inFlight?.cancel()
    let task = Task { await operation() }
    inFlight = task
    return task
  }
}
