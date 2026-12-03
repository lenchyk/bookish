//
//  Action.swift
//  Bookish
//

import Foundation

enum Action: Equatable {
  case booksList(BooksListAction)
  case bookUpdated(Book)
  case bookDeleted(Book.ID)
}

enum BooksListAction: Equatable {
  case refresh
  case loadNextPage
  case pageLoaded(books: [Book], page: Int, hasMore: Bool)
  case failed(String)
  case queryChanged(String)
  case searchLoaded(query: String, books: [Book])
  case searchFailed(query: String, message: String)
}
