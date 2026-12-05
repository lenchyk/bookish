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
    previous: AppState,
    dispatch: @escaping @MainActor (Action) -> Task<Void, Never>
  ) -> Task<Void, Never>?
}

@MainActor
@Observable
final class Store {
  private(set) var state: AppState

  private let reducer: (AppState, Action) -> AppState
  private let middlewares: [any Middleware]

  init(
    state: AppState,
    reducer: @escaping (AppState, Action) -> AppState,
    middlewares: [any Middleware]
  ) {
    self.state = state
    self.reducer = reducer
    self.middlewares = middlewares
  }

  @discardableResult
  func dispatch(_ action: Action) -> Task<Void, Never> {
    let previous = state
    let updated = reducer(state, action)
    state = updated
    let tasks = middlewares.compactMap { middleware in
      middleware.handle(action, updated, previous: previous) { action in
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
