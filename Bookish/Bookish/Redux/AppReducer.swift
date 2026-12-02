//
//  AppReducer.swift
//  Bookish
//

import Foundation

func appReducer(_ state: inout AppState, _ action: Action) {
  switch action {
  case .booksList(.loadFirstPage):
    state.booksList = .loading(showing: state.booksList.visiblePage)
  case .booksList(.loadNextPage):
    switch state.booksList {
    case .list(let page), .failed(_, let page?):
      if page.nextPage != nil {
        state.booksList = .loading(showing: page)
      }
    case .initial, .loading, .failed, .searchResults:
      break
    }
  case .booksList(.pageLoaded(let books, let page, let hasMore)):
    for book in books {
      state.books.byId[book.id] = book
    }
    var ids = page == 1 ? [] : state.booksList.visiblePage?.ids ?? []
    var seen = Set(ids)
    for book in books where seen.insert(book.id).inserted {
      ids.append(book.id)
    }
    state.booksList = .list(BooksPage(ids: ids, nextPage: hasMore ? page + 1 : nil))
  case .booksList(.failed(let message)):
    state.booksList = .failed(message: message, showing: state.booksList.visiblePage)
  case .bookUpdated(let book):
    state.books.byId[book.id] = book
  case .bookDeleted(let id):
    state.books.byId[id] = nil
    state.booksList = state.booksList.removing(id)
  }
}
