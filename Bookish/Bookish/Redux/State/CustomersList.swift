//
//  CustomersList.swift
//  Bookish
//
//  Created by Soroka, Olena on 04.10.2026.
//

import Foundation

struct CustomersList: Equatable {
  static let initial = CustomersList(ids: [], loadingState: .idle)

  let ids: [Customer.ID]
  let loadingState: LoadingState
}

func reducer(state: CustomersList, action: Action) -> CustomersList {
  state
}
