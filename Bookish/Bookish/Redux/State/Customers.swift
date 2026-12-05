//
//  Customers.swift
//  Bookish
//
//  Created by Soroka, Olena on 04.10.2026.
//

import Foundation

struct Customers: Equatable {
  static let initial = Customers(byId: [:])

  let byId: [Customer.ID: Customer]
}

func reducer(state: Customers, action: Action) -> Customers {
  state
}
