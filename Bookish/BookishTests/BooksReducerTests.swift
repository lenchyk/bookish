//
//  BooksReducerTests.swift
//  BookishTests
//

import Foundation
import Testing
@testable import Bookish

struct BooksReducerTests {
  @Test
  func `a book list failure keeps the visible page`() {
    let page = BooksPage(
      ids: [Book.ID(id: "1"), Book.ID(id: "2")],
      nextPage: 3
    )
    let state = makeState(booksList: .loading(showing: page))

    let next = reducer(state: state, action: .booksList(.failed("The network dropped")))

    #expect(next.booksList == .failed(message: "The network dropped", showing: page))
  }

  @Test
  func `a later page is appended without duplicate ids`() {
    let one = sampleBook(id: Book.ID(id: "1"), title: "Swift", price: 20)
    let two = sampleBook(id: Book.ID(id: "2"), title: "Clean Code", price: 30)
    let three = sampleBook(id: Book.ID(id: "3"), title: "Refactoring", price: 40)
    let state = makeState(
      books: [one, two],
      booksList: .loading(showing: BooksPage(ids: [one.id, two.id], nextPage: 2))
    )

    let next = reducer(
      state: state,
      action: .booksList(.pageLoaded(books: [two, three], page: 2, hasMore: true))
    )

    #expect(next.booksList == .list(BooksPage(ids: [one.id, two.id, three.id], nextPage: 3)))
    #expect(next.books.byId[three.id] == three)
  }

  @Test
  func `a next-page request is ignored while a load is in flight`() {
    let loading = BooksList.loading(showing: BooksPage(ids: [Book.ID(id: "1")], nextPage: 2))
    let state = makeState(booksList: loading)

    let next = reducer(state: state, action: .booksList(.loadNextPage))

    #expect(next.booksList == loading)
  }

  @Test
  func `a third character after trimming enters search mode`() {
    let page = BooksPage(ids: [Book.ID(id: "1")], nextPage: 2)
    var state = makeState(booksList: .list(page))

    state = reducer(state: state, action: .booksList(.queryChanged("  Sw  ")))

    #expect(state.searchQuery.text == "  Sw  ")
    #expect(state.booksList == .list(page))

    state = reducer(state: state, action: .booksList(.queryChanged("  Swi  ")))

    #expect(state.searchQuery.text == "  Swi  ")
    #expect(state.booksList == .loading(showing: nil))
  }

  @Test
  func `query changes under three characters leave the book list untouched`() {
    let loading = BooksList.loading(showing: BooksPage(ids: [Book.ID(id: "1")], nextPage: 2))
    var state = makeState(booksList: loading)

    state = reducer(state: state, action: .booksList(.queryChanged("S")))
    state = reducer(state: state, action: .booksList(.queryChanged(" Sw ")))
    state = reducer(state: state, action: .booksList(.queryChanged("")))

    #expect(state.booksList == loading)
  }

  @Test
  func `a search result for an older query is dropped`() {
    let book = sampleBook(id: Book.ID(id: "1"), title: "Swift", price: 20)
    var state = makeState(booksList: .loading(showing: nil), searchQuery: " Swif ")

    state = reducer(state: state, action: .booksList(.searchLoaded(query: "Swi", books: [book])))

    #expect(state.booksList == .loading(showing: nil))

    state = reducer(state: state, action: .booksList(.searchLoaded(query: "Swif", books: [book])))

    #expect(state.booksList == .searchResults(query: "Swif", ids: [book.id]))
    #expect(state.books.byId[book.id] == book)
  }

  @Test
  func `a book list page is dropped in search mode`() {
    let book = sampleBook(id: Book.ID(id: "1"), title: "Swift", price: 20)
    let state = makeState(booksList: .loading(showing: nil), searchQuery: "Swift")

    let next = reducer(
      state: state,
      action: .booksList(.pageLoaded(books: [book], page: 1, hasMore: true))
    )

    #expect(next.booksList == .loading(showing: nil))
    #expect(next.books.byId.isEmpty)
  }

  @Test
  func `a book list failure is dropped in search mode`() {
    let results = BooksList.searchResults(query: "Swift", ids: [Book.ID(id: "1")])
    let state = makeState(booksList: results, searchQuery: "Swift")

    let next = reducer(state: state, action: .booksList(.failed("The network dropped")))

    #expect(next.booksList == results)
  }

  @Test
  func `book details responses for another book leave the open screen alone`() {
    let open = Book.ID(id: "1")
    let stale = Book.ID(id: "2")
    var state = makeState(bookDetails: .loading(open))

    state = reducer(state: state, action: .bookDetails(.loaded(sampleBook(id: stale, title: "Late", price: 1))))
    state = reducer(state: state, action: .bookDetails(.saved(sampleBook(id: stale, title: "Late", price: 1))))
    state = reducer(state: state, action: .bookDetails(.deleted(stale)))
    state = reducer(state: state, action: .bookDetails(.failed(stale, message: "The network dropped")))

    #expect(state.bookDetails == .loading(open))
  }

  @Test
  func `a late save or delete for a book no longer open still reaches the book list`() {
    let open = Book.ID(id: "1")
    let saved = sampleBook(id: Book.ID(id: "2"), title: "Clean Code", price: 30)
    let deleted = sampleBook(id: Book.ID(id: "3"), title: "Refactoring", price: 40)
    var state = makeState(
      books: [saved, deleted],
      booksList: .list(BooksPage(ids: [saved.id, deleted.id], nextPage: nil)),
      bookDetails: .loaded(open)
    )

    state = reducer(
      state: state,
      action: .bookDetails(.saved(sampleBook(id: saved.id, title: "Clean Code 2", price: 30)))
    )
    state = reducer(state: state, action: .bookDetails(.deleted(deleted.id)))

    #expect(state.books.byId[saved.id]?.title == "Clean Code 2")
    #expect(state.books.byId[deleted.id] == nil)
    #expect(state.booksList == .list(BooksPage(ids: [saved.id], nextPage: nil)))
    #expect(state.bookDetails == .loaded(open))
  }

  @Test
  func `book changes are ignored while a request for the book is in flight`() {
    let id = Book.ID(id: "1")
    var state = makeState(bookDetails: .deleting(id))

    state = reducer(state: state, action: .bookDetails(.save(id, sampleUpdate(title: "Updated Swift"))))
    state = reducer(state: state, action: .bookDetails(.delete(id)))
    state = reducer(state: state, action: .bookDetails(.loaded(sampleBook(id: id, title: "Swift", price: 20))))

    #expect(state.bookDetails == .deleting(id))
  }

  @Test
  func `a deleted book is removed from the search results showing it`() {
    let id = Book.ID(id: "1")
    let other = Book.ID(id: "2")
    let state = makeState(
      books: [
        sampleBook(id: id, title: "Swift", price: 20),
        sampleBook(id: other, title: "Swift Again", price: 30)
      ],
      booksList: .searchResults(query: "Swift", ids: [id, other]),
      searchQuery: "Swift",
      bookDetails: .deleting(id)
    )

    let next = reducer(state: state, action: .bookDetails(.deleted(id)))

    #expect(next.bookDetails == .deleted(id))
    #expect(next.books.byId[id] == nil)
    #expect(next.books.byId[other]?.title == "Swift Again")
    #expect(next.booksList == .searchResults(query: "Swift", ids: [other]))
  }
}

func makeState(
  books: [Book] = [],
  booksList: BooksList = .initial,
  searchQuery: String = "",
  bookDetails: BookDetails = .initial
) -> AppState {
  let initial = AppState.initial
  return AppState(
    books: Books(
      byId: Dictionary(uniqueKeysWithValues: books.map { ($0.id, $0) }),
      authors: initial.books.authors,
      genres: initial.books.genres
    ),
    booksList: booksList,
    searchQuery: SearchQuery(text: searchQuery),
    bookDetails: bookDetails,
    authors: initial.authors,
    genres: initial.genres,
    bookGenres: initial.bookGenres,
    currencies: initial.currencies,
    customers: initial.customers,
    customersList: initial.customersList,
    orders: initial.orders,
    ordersList: initial.ordersList,
    orderDetails: initial.orderDetails
  )
}
