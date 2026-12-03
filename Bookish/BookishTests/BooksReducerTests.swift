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
    var state = AppState()
    state.booksList = .loading(showing: page)

    appReducer(&state, .booksList(.failed("The network dropped")))

    #expect(state.booksList == .failed(message: "The network dropped", showing: page))
  }

  @Test
  func `a later page is appended without duplicate ids`() {
    let one = sampleBook(id: Book.ID(id: "1"), title: "Swift", price: 20)
    let two = sampleBook(id: Book.ID(id: "2"), title: "Clean Code", price: 30)
    let three = sampleBook(id: Book.ID(id: "3"), title: "Refactoring", price: 40)
    var state = AppState()
    state.books.byId = [one.id: one, two.id: two]
    state.booksList = .loading(showing: BooksPage(ids: [one.id, two.id], nextPage: 2))

    appReducer(&state, .booksList(.pageLoaded(books: [two, three], page: 2, hasMore: true)))

    #expect(state.booksList == .list(BooksPage(ids: [one.id, two.id, three.id], nextPage: 3)))
    #expect(state.books.byId[three.id] == three)
  }

  @Test
  func `a next-page request is ignored while a load is in flight`() {
    let loading = BooksList.loading(showing: BooksPage(ids: [Book.ID(id: "1")], nextPage: 2))
    var state = AppState()
    state.booksList = loading

    appReducer(&state, .booksList(.loadNextPage))

    #expect(state.booksList == loading)
  }

  @Test
  func `a third character after trimming enters search mode`() {
    let page = BooksPage(ids: [Book.ID(id: "1")], nextPage: 2)
    var state = AppState()
    state.booksList = .list(page)

    appReducer(&state, .booksList(.queryChanged("  Sw  ")))

    #expect(state.searchQuery == "  Sw  ")
    #expect(state.booksList == .list(page))

    appReducer(&state, .booksList(.queryChanged("  Swi  ")))

    #expect(state.searchQuery == "  Swi  ")
    #expect(state.booksList == .loading(showing: nil))
  }

  @Test
  func `query changes under three characters leave the book list untouched`() {
    let loading = BooksList.loading(showing: BooksPage(ids: [Book.ID(id: "1")], nextPage: 2))
    var state = AppState()
    state.booksList = loading

    appReducer(&state, .booksList(.queryChanged("S")))
    appReducer(&state, .booksList(.queryChanged(" Sw ")))
    appReducer(&state, .booksList(.queryChanged("")))

    #expect(state.booksList == loading)
  }

  @Test
  func `a search result for an older query is dropped`() {
    let book = sampleBook(id: Book.ID(id: "1"), title: "Swift", price: 20)
    var state = AppState()
    state.searchQuery = " Swif "
    state.booksList = .loading(showing: nil)

    appReducer(&state, .booksList(.searchLoaded(query: "Swi", books: [book])))

    #expect(state.booksList == .loading(showing: nil))

    appReducer(&state, .booksList(.searchLoaded(query: "Swif", books: [book])))

    #expect(state.booksList == .searchResults(query: "Swif", ids: [book.id]))
    #expect(state.books.byId[book.id] == book)
  }

  @Test
  func `a book list page is dropped in search mode`() {
    let book = sampleBook(id: Book.ID(id: "1"), title: "Swift", price: 20)
    var state = AppState()
    state.searchQuery = "Swift"
    state.booksList = .loading(showing: nil)

    appReducer(&state, .booksList(.pageLoaded(books: [book], page: 1, hasMore: true)))

    #expect(state.booksList == .loading(showing: nil))
    #expect(state.books.byId.isEmpty)
  }

  @Test
  func `a book list failure is dropped in search mode`() {
    let results = BooksList.searchResults(query: "Swift", ids: [Book.ID(id: "1")])
    var state = AppState()
    state.searchQuery = "Swift"
    state.booksList = results

    appReducer(&state, .booksList(.failed("The network dropped")))

    #expect(state.booksList == results)
  }

  @Test
  func `book details responses for another book leave the open screen alone`() {
    let open = Book.ID(id: "1")
    let stale = Book.ID(id: "2")
    var state = AppState()
    state.bookDetails = .loading(open)

    appReducer(&state, .bookDetails(.loaded(sampleBook(id: stale, title: "Late", price: 1))))
    appReducer(&state, .bookDetails(.saved(sampleBook(id: stale, title: "Late", price: 1))))
    appReducer(&state, .bookDetails(.deleted(stale)))
    appReducer(&state, .bookDetails(.failed(stale, message: "The network dropped")))

    #expect(state.bookDetails == .loading(open))
  }

  @Test
  func `a late save or delete for a book no longer open still reaches the book list`() {
    let open = Book.ID(id: "1")
    let saved = sampleBook(id: Book.ID(id: "2"), title: "Clean Code", price: 30)
    let deleted = sampleBook(id: Book.ID(id: "3"), title: "Refactoring", price: 40)
    var state = AppState()
    state.books.byId = [saved.id: saved, deleted.id: deleted]
    state.booksList = .list(BooksPage(ids: [saved.id, deleted.id], nextPage: nil))
    state.bookDetails = .loaded(open)

    appReducer(&state, .bookDetails(.saved(sampleBook(id: saved.id, title: "Clean Code 2", price: 30))))
    appReducer(&state, .bookDetails(.deleted(deleted.id)))

    #expect(state.books.byId[saved.id]?.title == "Clean Code 2")
    #expect(state.books.byId[deleted.id] == nil)
    #expect(state.booksList == .list(BooksPage(ids: [saved.id], nextPage: nil)))
    #expect(state.bookDetails == .loaded(open))
  }

  @Test
  func `book changes are ignored while a request for the book is in flight`() {
    let id = Book.ID(id: "1")
    var state = AppState()
    state.bookDetails = .deleting(id)

    appReducer(&state, .bookDetails(.save(id, sampleUpdate(title: "Updated Swift"))))
    appReducer(&state, .bookDetails(.delete(id)))
    appReducer(&state, .bookDetails(.loaded(sampleBook(id: id, title: "Swift", price: 20))))

    #expect(state.bookDetails == .deleting(id))
  }

  @Test
  func `a deleted book is removed from the search results showing it`() {
    let id = Book.ID(id: "1")
    let other = Book.ID(id: "2")
    var state = AppState()
    state.books.byId = [
      id: sampleBook(id: id, title: "Swift", price: 20),
      other: sampleBook(id: other, title: "Swift Again", price: 30)
    ]
    state.searchQuery = "Swift"
    state.booksList = .searchResults(query: "Swift", ids: [id, other])
    state.bookDetails = .deleting(id)

    appReducer(&state, .bookDetails(.deleted(id)))

    #expect(state.bookDetails == .deleted(id))
    #expect(state.books.byId[id] == nil)
    #expect(state.books.byId[other]?.title == "Swift Again")
    #expect(state.booksList == .searchResults(query: "Swift", ids: [other]))
  }
}
