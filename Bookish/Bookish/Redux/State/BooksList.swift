//
//  BooksList.swift
//  Bookish
//
//  Created by Soroka, Olena on 04.10.2026.
//

import Foundation

struct BooksPage: Equatable {
  let ids: [Book.ID]
  let nextPage: Int?
}

enum BooksList: Equatable {
  case initial
  case loading(showing: BooksPage?)
  case list(BooksPage)
  case failed(message: String, showing: BooksPage?)
  case searchResults(query: String, ids: [Book.ID])

  var visiblePage: BooksPage? {
    switch self {
    case .initial, .searchResults:
      nil
    case .loading(let showing), .failed(_, let showing):
      showing
    case .list(let page):
      page
    }
  }

  func removing(_ id: Book.ID) -> BooksList {
    switch self {
    case .initial:
      self
    case .loading(let showing):
      .loading(showing: showing?.removing(id))
    case .list(let page):
      .list(page.removing(id))
    case .failed(let message, let showing):
      .failed(message: message, showing: showing?.removing(id))
    case .searchResults(let query, let ids):
      .searchResults(query: query, ids: ids.filter { $0 != id })
    }
  }
}

extension BooksPage {
  func removing(_ id: Book.ID) -> BooksPage {
    BooksPage(ids: ids.filter { $0 != id }, nextPage: nextPage)
  }
}

func reducer(state: BooksList, action: Action, searchQuery: SearchQuery) -> BooksList {
  switch action {
  case .booksList(.refresh):
    return .loading(showing: state.visiblePage)
  case .booksList(.loadNextPage):
    switch state {
    case .list(let page), .failed(_, let page?):
      return page.nextPage != nil ? .loading(showing: page) : state
    case .initial, .loading, .failed, .searchResults:
      return state
    }
  case .booksList(.pageLoaded(let books, let page, let hasMore)):
    guard searchQuery.searchModeQuery == nil else { return state }
    var ids = page == 1 ? [] : state.visiblePage?.ids ?? []
    var seen = Set(ids)
    for book in books where seen.insert(book.id).inserted {
      ids.append(book.id)
    }
    return .list(BooksPage(ids: ids, nextPage: hasMore ? page + 1 : nil))
  case .booksList(.failed(let message)):
    guard searchQuery.searchModeQuery == nil else { return state }
    return .failed(message: message, showing: state.visiblePage)
  case .booksList(.queryChanged(let query)):
    guard SearchQuery(text: query).searchModeQuery != searchQuery.searchModeQuery else { return state }
    return .loading(showing: nil)
  case .booksList(.searchLoaded(let query, let books)):
    guard query == searchQuery.searchModeQuery else { return state }
    return .searchResults(query: query, ids: books.map(\.id))
  case .booksList(.searchFailed(let query, let message)):
    guard query == searchQuery.searchModeQuery else { return state }
    return .failed(message: message, showing: nil)
  case .bookDetails(.deleted(let id)):
    return state.removing(id)
  case .bookDetails:
    return state
  }
}
