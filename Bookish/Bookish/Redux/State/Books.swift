//
//  Books.swift
//  Bookish
//
//  Created by Soroka, Olena on 04.10.2026.
//

import Foundation

struct Books: Equatable {
  static let initial = Books(byId: [:], authors: [:], genres: [:])

  let byId: [Book.ID: Book]
  let authors: [Book.ID: [Author.ID]]
  let genres: [Book.ID: [Genre.ID]]
}

func reducer(state: Books, action: Action, searchQuery: SearchQuery) -> Books {
  switch action {
  case .booksList(.pageLoaded(let books, _, _)):
    searchQuery.modeQuery == nil ? state.upserting(books) : state
  case .booksList(.searchLoaded(let query, let books)):
    query == searchQuery.modeQuery ? state.upserting(books) : state
  case .bookDetails(.loaded(let book)), .bookDetails(.saved(let book)):
    state.upserting([book])
  case .bookDetails(.deleted(let id)):
    Books(
      byId: state.byId.filter { $0.key != id },
      authors: state.authors,
      genres: state.genres
    )
  case .booksList, .bookDetails:
    state
  }
}

private extension Books {
  func upserting(_ books: [Book]) -> Books {
    Books(
      byId: byId.merging(books.map { ($0.id, $0) }) { $1 },
      authors: authors,
      genres: genres
    )
  }
}
