//
//  AppState.swift
//  Bookish
//
//  Created by Soroka, Olena on 04.10.2026.
//

import Foundation

struct AppState: Equatable {
  static let initial = AppState(
    books: .initial,
    booksList: .initial,
    searchQuery: .initial,
    bookDetails: .initial,
    authors: .initial,
    genres: .initial,
    bookGenres: .initial,
    currencies: .initial,
    customers: .initial,
    customersList: .initial,
    orders: .initial,
    ordersList: .initial,
    orderDetails: .initial
  )

  let books: Books
  let booksList: BooksList
  let searchQuery: SearchQuery
  let bookDetails: BookDetails
  let authors: Authors
  let genres: Genres
  let bookGenres: BookGenres
  let currencies: Currencies
  let customers: Customers
  let customersList: CustomersList
  let orders: Orders
  let ordersList: OrdersList
  let orderDetails: OrderDetails
}

extension AppState {
  var searchModeQuery: String? {
    searchQuery.searchModeQuery
  }
}

func reducer(state: AppState, action: Action) -> AppState {
  AppState(
    books: reducer(state: state.books, action: action, searchQuery: state.searchQuery),
    booksList: reducer(state: state.booksList, action: action, searchQuery: state.searchQuery),
    searchQuery: reducer(state: state.searchQuery, action: action),
    bookDetails: reducer(state: state.bookDetails, action: action),
    authors: reducer(state: state.authors, action: action),
    genres: reducer(state: state.genres, action: action),
    bookGenres: reducer(state: state.bookGenres, action: action),
    currencies: reducer(state: state.currencies, action: action),
    customers: reducer(state: state.customers, action: action),
    customersList: reducer(state: state.customersList, action: action),
    orders: reducer(state: state.orders, action: action),
    ordersList: reducer(state: state.ordersList, action: action),
    orderDetails: reducer(state: state.orderDetails, action: action)
  )
}
