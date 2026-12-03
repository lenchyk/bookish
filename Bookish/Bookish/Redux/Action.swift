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
  case loadFirstPage
  case loadNextPage
  case pageLoaded(books: [Book], page: Int, hasMore: Bool)
  case failed(String)
}
