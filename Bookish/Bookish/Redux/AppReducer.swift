//
//  AppReducer.swift
//  Bookish
//

import Foundation

func appReducer(_ state: inout AppState, _ action: Action) {
  switch action {
  case .booksList(.refresh):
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
    guard state.searchModeQuery == nil else { break }
    state.books.upsert(books)
    var ids = page == 1 ? [] : state.booksList.visiblePage?.ids ?? []
    var seen = Set(ids)
    for book in books where seen.insert(book.id).inserted {
      ids.append(book.id)
    }
    state.booksList = .list(BooksPage(ids: ids, nextPage: hasMore ? page + 1 : nil))
  case .booksList(.failed(let message)):
    guard state.searchModeQuery == nil else { break }
    state.booksList = .failed(message: message, showing: state.booksList.visiblePage)
  case .booksList(.queryChanged(let query)):
    let previousSearch = state.searchModeQuery
    state.searchQuery = query
    if state.searchModeQuery != previousSearch {
      state.booksList = .loading(showing: nil)
    }
  case .booksList(.searchLoaded(let query, let books)):
    guard query == state.searchModeQuery else { break }
    state.books.upsert(books)
    state.booksList = .searchResults(query: query, ids: books.map(\.id))
  case .booksList(.searchFailed(let query, let message)):
    guard query == state.searchModeQuery else { break }
    state.booksList = .failed(message: message, showing: nil)
  case .bookDetails(let action):
    bookDetailsReducer(&state, action)
  }
}

private func bookDetailsReducer(_ state: inout AppState, _ action: BookDetailsAction) {
  switch action {
  case .load(let id):
    state.bookDetails = .loading(id)
  case .loaded(let book):
    state.books.upsert([book])
    if state.bookDetails == .loading(book.id) {
      state.bookDetails = .loaded(book.id)
    }
  case .save(let id, _):
    if state.bookDetails.acceptsChanges(to: id) {
      state.bookDetails = .saving(id)
    }
  case .saved(let book):
    state.books.upsert([book])
    if state.bookDetails == .saving(book.id) {
      state.bookDetails = .loaded(book.id)
    }
  case .delete(let id):
    if state.bookDetails.acceptsChanges(to: id) {
      state.bookDetails = .deleting(id)
    }
  case .deleted(let id):
    state.books.byId[id] = nil
    state.booksList = state.booksList.removing(id)
    if state.bookDetails == .deleting(id) {
      state.bookDetails = .deleted(id)
    }
  case .failed(let id, let message):
    switch state.bookDetails {
    case .loading(id), .saving(id), .deleting(id):
      state.bookDetails = .failed(id, message: message)
    case .initial, .loading, .loaded, .saving, .deleting, .deleted, .failed:
      break
    }
  }
}
