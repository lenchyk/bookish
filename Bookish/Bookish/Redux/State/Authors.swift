//
//  Authors.swift
//  Bookish
//
//  Created by Soroka, Olena on 04.10.2026.
//

import Foundation

struct Authors: Equatable {
  static let initial = Authors(byId: [:], books: [:])

  let byId: [Author.ID: Author]
  let books: [Author.ID: [Book.ID]]
}

func reducer(state: Authors, action: Action) -> Authors {
  state
}
