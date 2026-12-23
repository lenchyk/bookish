//
//  Currencies.swift
//  Bookish
//
//  Created by Soroka, Olena on 04.10.2026.
//

import Foundation

struct Currencies: Equatable {
  static let initial = Currencies(byId: [:])

  let byId: [Currency.ID: Currency]
}

func reducer(state: Currencies, action: Action) -> Currencies {
  state
}
