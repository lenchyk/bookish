//
//  OrderDetails.swift
//  Bookish
//
//  Created by Soroka, Olena on 04.10.2026.
//

import Foundation

struct OrderDetails: Equatable {
  static let initial = OrderDetails(loadingStateById: [:])

  let loadingStateById: [Order.ID: LoadingState]
}

func reducer(state: OrderDetails, action: Action) -> OrderDetails {
  state
}
