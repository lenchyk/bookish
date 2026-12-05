//
//  Orders.swift
//  Bookish
//
//  Created by Soroka, Olena on 04.10.2026.
//

import Foundation

struct Orders: Equatable {
  static let initial = Orders(byId: [:])

  let byId: [Order.ID: Order]
}

func reducer(state: Orders, action: Action) -> Orders {
  state
}
