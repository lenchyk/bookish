//
//  BookGenres.swift
//  Bookish
//
//  Created by Soroka, Olena on 04.10.2026.
//

import Foundation

struct BookGenres: Equatable {
  static let initial = BookGenres(genreIdsByBookId: [:], bookIdsByGenreId: [:])

  let genreIdsByBookId: [Book.ID: [Genre.ID]]
  let bookIdsByGenreId: [Genre.ID: [Book.ID]]
}

func reducer(state: BookGenres, action: Action) -> BookGenres {
  state
}
