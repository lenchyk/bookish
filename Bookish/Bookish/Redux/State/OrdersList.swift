//
//  OrdersList.swift
//  Bookish
//
//  Created by Soroka, Olena on 04.10.2026.
//

import Foundation

struct OrdersList: Equatable {
  static let initial = OrdersList(ids: [], loadingState: .idle)

  let ids: [Order.ID]
  let loadingState: LoadingState
}

func reducer(state: OrdersList, action: Action) -> OrdersList {
  state
}
