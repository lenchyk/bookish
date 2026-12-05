//
//  AppState.swift
//  Bookish
//
//  Created by Soroka, Olena on 04.10.2026.
//

import Foundation

struct AppState: Equatable {
  var books = Books()
  var booksList: BooksList = .initial
  var searchQuery = ""
  var bookDetails: BookDetails = .initial
  var authors = Authors()
  var genres = Genres()
  var bookGenres = BookGenres()
  var currencies = Currencies()
  var customers = Customers()
  var customersList = CustomersList()
  var orders = Orders()
  var ordersList = OrdersList()
  var orderDetails = OrderDetails()
}

extension AppState {
  static let searchModeMinimumLength = 3

  var searchModeQuery: String? {
    let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
    return query.count >= Self.searchModeMinimumLength ? query : nil
  }
}
