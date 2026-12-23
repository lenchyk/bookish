//
//  Genres.swift
//  Bookish
//
//  Created by Soroka, Olena on 04.10.2026.
//

import Foundation

struct Genres: Equatable {
  static let initial = Genres(byId: [:], books: [:])

  let byId: [Genre.ID: Genre]
  let books: [Genre.ID: [Book.ID]]
}

func reducer(state: Genres, action: Action) -> Genres {
  state
}
