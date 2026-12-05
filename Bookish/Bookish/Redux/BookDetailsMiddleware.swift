//
//  BookDetailsMiddleware.swift
//  Bookish
//

import Foundation

@MainActor
final class BookDetailsMiddleware: Middleware {
  private let service: BooksApplicationService

  init(service: BooksApplicationService) {
    self.service = service
  }

  func handle(
    _ action: Action,
    _ state: AppState,
    previous: AppState,
    dispatch: @escaping @MainActor (Action) -> Task<Void, Never>
  ) -> Task<Void, Never>? {
    switch action {
    case .bookDetails(.load(let id)):
      return perform(for: id, dispatch: dispatch) {
        .loaded(try await self.service.getBook(by: id))
      }
    case .bookDetails(.save(let id, let update)):
      guard state.bookDetails != previous.bookDetails else { return nil }
      return perform(for: id, dispatch: dispatch) {
        try await self.service.updateBook(id: id, update: update)
        return .saved(try await self.service.getBook(by: id))
      }
    case .bookDetails(.delete(let id)):
      guard state.bookDetails != previous.bookDetails else { return nil }
      return perform(for: id, dispatch: dispatch) {
        try await self.service.deleteBook(id: id)
        return .deleted(id)
      }
    default:
      return nil
    }
  }

  private func perform(
    for id: Book.ID,
    dispatch: @escaping @MainActor (Action) -> Task<Void, Never>,
    _ operation: @escaping @MainActor () async throws -> BookDetailsAction
  ) -> Task<Void, Never> {
    Task {
      do {
        await dispatch(.bookDetails(try await operation())).value
      } catch {
        await dispatch(.bookDetails(.failed(id, message: error.localizedDescription))).value
      }
    }
  }
}
