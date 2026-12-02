//
//  BookListMiddleware.swift
//  Bookish
//

import Foundation

@MainActor
struct BookListMiddleware: Middleware {
  let service: BooksApplicationService

  func handle(
    _ action: Action,
    _ state: AppState,
    dispatch: @escaping @MainActor (Action) -> Task<Void, Never>
  ) -> Task<Void, Never>? {
    guard case .booksList(.loadFirstPage) = action else { return nil }

    return Task {
      do {
        let response = try await service.getBooks(page: 1)
        await dispatch(
          .booksList(
            .pageLoaded(books: response.data, page: response.page, hasMore: response.hasMore)
          )
        ).value
      } catch is CancellationError {
        return
      } catch {
        await dispatch(.booksList(.failed(error.localizedDescription))).value
      }
    }
  }
}
