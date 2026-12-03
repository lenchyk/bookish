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
    previous: AppState,
    dispatch: @escaping @MainActor (Action) -> Task<Void, Never>
  ) -> Task<Void, Never>? {
    switch action {
    case .booksList(.loadFirstPage):
      return load(page: 1, dispatch: dispatch)
    case .booksList(.loadNextPage):
      guard state.booksList != previous.booksList,
            case .loading(let showing?) = state.booksList,
            let page = showing.nextPage
      else { return nil }
      return load(page: page, dispatch: dispatch)
    default:
      return nil
    }
  }

  private func load(
    page: Int,
    dispatch: @escaping @MainActor (Action) -> Task<Void, Never>
  ) -> Task<Void, Never> {
    Task {
      do {
        let response = try await service.getBooks(page: page)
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
