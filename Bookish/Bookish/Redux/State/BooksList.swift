//
//  BooksList.swift
//  Bookish
//
//  Created by Soroka, Olena on 04.10.2026.
//

import Foundation

struct BooksPage: Equatable {
  var ids: [Book.ID]
  var nextPage: Int?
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
