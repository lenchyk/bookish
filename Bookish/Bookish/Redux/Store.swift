//
//  Store.swift
//  Bookish
//

import Foundation
import Observation

@MainActor
protocol Middleware {
  func handle(
    _ action: Action,
    _ state: AppState,
    dispatch: @escaping @MainActor (Action) -> Task<Void, Never>
  ) -> Task<Void, Never>?
}

@MainActor
@Observable
final class Store {
  private(set) var state: AppState

  private let reducer: (inout AppState, Action) -> Void
  private let middlewares: [any Middleware]

  init(
    state: AppState,
    reducer: @escaping (inout AppState, Action) -> Void,
    middlewares: [any Middleware]
  ) {
    self.state = state
    self.reducer = reducer
    self.middlewares = middlewares
  }

  @discardableResult
  func dispatch(_ action: Action) -> Task<Void, Never> {
    var updated = state
    reducer(&updated, action)
    state = updated
    let tasks = middlewares.compactMap { middleware in
      middleware.handle(action, updated) { action in
        self.dispatch(action)
      }
    }
    return Task {
      for task in tasks {
        await task.value
      }
    }
  }
}
