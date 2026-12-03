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
