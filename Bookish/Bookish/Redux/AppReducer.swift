//
//  AppReducer.swift
//  Bookish
//

import Foundation

func appReducer(_ state: inout AppState, _ action: Action) {
  switch action {
  case .booksList(.loadFirstPage):
    state.booksList = .loading(showing: state.booksList.visiblePage)
  case .booksList(.pageLoaded(let books, let page, let hasMore)):
    for book in books {
      state.books.byId[book.id] = book
    }
    state.booksList = .list(
      BooksPage(
        ids: books.map(\.id),
        nextPage: hasMore ? page + 1 : nil
      )
    )
  case .booksList(.failed(let message)):
    state.booksList = .failed(message: message, showing: state.booksList.visiblePage)
  case .bookUpdated(let book):
    state.books.byId[book.id] = book
  case .bookDeleted(let id):
    state.books.byId[id] = nil
    state.booksList = state.booksList.removing(id)
  }
}
