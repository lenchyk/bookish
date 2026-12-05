//
//  SearchQuery.swift
//  Bookish
//

import Foundation

struct SearchQuery: Equatable {
  static let searchModeMinimumLength = 3
  static let initial = SearchQuery(text: "")

  let text: String

  var searchModeQuery: String? {
    let query = text.trimmingCharacters(in: .whitespacesAndNewlines)
    return query.count >= Self.searchModeMinimumLength ? query : nil
  }
}

func reducer(state: SearchQuery, action: Action) -> SearchQuery {
  switch action {
  case .booksList(.queryChanged(let query)):
    SearchQuery(text: query)
  case .booksList, .bookDetails:
    state
  }
}
