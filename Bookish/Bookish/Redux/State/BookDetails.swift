//
//  BookDetails.swift
//  Bookish
//

import Foundation

enum BookDetails: Equatable {
  case initial
  case loading(Book.ID)
  case loaded(Book.ID)
  case saving(Book.ID)
  case deleting(Book.ID)
  case deleted(Book.ID)
  case failed(Book.ID, message: String)

  var bookId: Book.ID? {
    switch self {
    case .initial:
      nil
    case .loading(let id), .loaded(let id), .saving(let id), .deleting(let id),
      .deleted(let id), .failed(let id, _):
      id
    }
  }

  func acceptsChanges(to id: Book.ID) -> Bool {
    switch self {
    case .loaded(id), .failed(id, _):
      true
    case .initial, .loading, .loaded, .saving, .deleting, .deleted, .failed:
      false
    }
  }
}

func reducer(state: BookDetails, action: Action) -> BookDetails {
  switch action {
  case .bookDetails(.load(let id)):
    .loading(id)
  case .bookDetails(.loaded(let book)):
    state == .loading(book.id) ? .loaded(book.id) : state
  case .bookDetails(.save(let id, _)):
    state.acceptsChanges(to: id) ? .saving(id) : state
  case .bookDetails(.saved(let book)):
    state == .saving(book.id) ? .loaded(book.id) : state
  case .bookDetails(.delete(let id)):
    state.acceptsChanges(to: id) ? .deleting(id) : state
  case .bookDetails(.deleted(let id)):
    state == .deleting(id) ? .deleted(id) : state
  case .bookDetails(.failed(let id, let message)):
    switch state {
    case .loading(id), .saving(id), .deleting(id):
      .failed(id, message: message)
    case .initial, .loading, .loaded, .saving, .deleting, .deleted, .failed:
      state
    }
  case .booksList:
    state
  }
}
