//
//  Action.swift
//  Bookish
//

import Foundation

enum Action: Equatable {
  case booksList(BooksListAction)
  case bookDetails(BookDetailsAction)
}

enum BookDetailsAction: Equatable {
  case load(Book.ID)
  case loaded(Book)
  case save(Book.ID, BookUpdate)
  case saved(Book)
  case delete(Book.ID)
  case deleted(Book.ID)
  case failed(Book.ID, message: String)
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
