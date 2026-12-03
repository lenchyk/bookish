//
//  BookListStoreTests.swift
//  BookishTests
//

import Foundation
import Testing
@testable import Bookish

@MainActor
struct BookListStoreTests {
  @Test
  func `loading the book list stores page 1`() async throws {
    let book = sampleBook(id: Book.ID(id: "1"), title: "Swift", price: 20)
    let api = MockBooksAPIClient()
    api.booksResponseToReturn = BooksResponse(
      data: [book],
      page: 1,
      limit: 50,
      total: 2,
      hasMore: true
    )
    let store = try makeBookListStore(api: api)

    await store.dispatch(.booksList(.loadFirstPage)).value

    #expect(store.state.books.byId[book.id] == book)
    #expect(store.state.booksList == .list(BooksPage(ids: [book.id], nextPage: 2)))
  }

  @Test
  func `a failed first load records the error`() async throws {
    let api = MockBooksAPIClient()
    let error = APIError.httpStatus(500)
    api.errorToThrow = error
    let store = try makeBookListStore(api: api)

    await store.dispatch(.booksList(.loadFirstPage)).value

    #expect(store.state.booksList == .failed(message: error.localizedDescription, showing: nil))
    #expect(store.state.books.byId.isEmpty)
  }

  @Test
  func `refreshing the book list replaces page 1`() async throws {
    let id = Book.ID(id: "1")
    let api = MockBooksAPIClient()
    api.booksResponseToReturn = BooksResponse(
      data: [sampleBook(id: id, title: "Swift", price: 20)],
      page: 1,
      limit: 50,
      total: 1,
      hasMore: true
    )
    let store = try makeBookListStore(api: api)
    await store.dispatch(.booksList(.loadFirstPage)).value

    api.booksResponseToReturn = BooksResponse(
      data: [sampleBook(id: id, title: "Updated Swift", price: 22)],
      page: 1,
      limit: 50,
      total: 1,
      hasMore: false
    )
    await store.dispatch(.booksList(.loadFirstPage)).value

    #expect(store.state.books.byId[id]?.title == "Updated Swift")
    #expect(store.state.books.byId[id]?.prices.first?.price == 22)
    #expect(store.state.booksList == .list(BooksPage(ids: [id], nextPage: nil)))
  }

  @Test
  func `the next page is appended after page 1`() async throws {
    let one = sampleBook(id: Book.ID(id: "1"), title: "Swift", price: 20)
    let two = sampleBook(id: Book.ID(id: "2"), title: "Clean Code", price: 30)
    let api = MockBooksAPIClient()
    api.booksResponsesByPage = [
      1: BooksResponse(data: [one], page: 1, limit: 50, total: 3, hasMore: true),
      2: BooksResponse(data: [two], page: 2, limit: 50, total: 3, hasMore: true)
    ]
    let store = try makeBookListStore(api: api)
    await store.dispatch(.booksList(.loadFirstPage)).value

    let nextPage = store.dispatch(.booksList(.loadNextPage))
    #expect(store.state.booksList == .loading(showing: BooksPage(ids: [one.id], nextPage: 2)))
    await nextPage.value

    #expect(store.state.booksList == .list(BooksPage(ids: [one.id, two.id], nextPage: 3)))
    #expect(store.state.books.byId[two.id] == two)
  }

  @Test
  func `the last page stops pagination`() async throws {
    let one = sampleBook(id: Book.ID(id: "1"), title: "Swift", price: 20)
    let two = sampleBook(id: Book.ID(id: "2"), title: "Clean Code", price: 30)
    let api = MockBooksAPIClient()
    api.booksResponsesByPage = [
      1: BooksResponse(data: [one], page: 1, limit: 50, total: 1, hasMore: false),
      2: BooksResponse(data: [two], page: 2, limit: 50, total: 2, hasMore: false)
    ]
    let store = try makeBookListStore(api: api)
    await store.dispatch(.booksList(.loadFirstPage)).value

    await store.dispatch(.booksList(.loadNextPage)).value

    #expect(store.state.booksList == .list(BooksPage(ids: [one.id], nextPage: nil)))
    #expect(api.requestedBookPages == [1])
  }

  @Test
  func `a next-page request while one is in flight makes no extra request`() async throws {
    let one = sampleBook(id: Book.ID(id: "1"), title: "Swift", price: 20)
    let two = sampleBook(id: Book.ID(id: "2"), title: "Clean Code", price: 30)
    let api = MockBooksAPIClient()
    api.booksResponsesByPage = [
      1: BooksResponse(data: [one], page: 1, limit: 50, total: 3, hasMore: true),
      2: BooksResponse(data: [two], page: 2, limit: 50, total: 3, hasMore: true)
    ]
    let store = try makeBookListStore(api: api)
    await store.dispatch(.booksList(.loadFirstPage)).value

    let first = store.dispatch(.booksList(.loadNextPage))
    let second = store.dispatch(.booksList(.loadNextPage))
    await first.value
    await second.value

    #expect(api.requestedBookPages == [1, 2])
    #expect(store.state.booksList == .list(BooksPage(ids: [one.id, two.id], nextPage: 3)))
  }

  @Test
  func `a failed later page keeps page 1 and a retry loads it again`() async throws {
    let one = sampleBook(id: Book.ID(id: "1"), title: "Swift", price: 20)
    let two = sampleBook(id: Book.ID(id: "2"), title: "Clean Code", price: 30)
    let api = MockBooksAPIClient()
    api.booksResponsesByPage = [
      1: BooksResponse(data: [one], page: 1, limit: 50, total: 2, hasMore: true),
      2: BooksResponse(data: [two], page: 2, limit: 50, total: 2, hasMore: false)
    ]
    let store = try makeBookListStore(api: api)
    await store.dispatch(.booksList(.loadFirstPage)).value

    let error = APIError.httpStatus(500)
    api.errorToThrow = error
    await store.dispatch(.booksList(.loadNextPage)).value

    let pageOne = BooksPage(ids: [one.id], nextPage: 2)
    #expect(store.state.booksList == .failed(message: error.localizedDescription, showing: pageOne))

    api.errorToThrow = nil
    await store.dispatch(.booksList(.loadNextPage)).value

    #expect(store.state.booksList == .list(BooksPage(ids: [one.id, two.id], nextPage: nil)))
  }
}

@MainActor
private func makeBookListStore(api: MockBooksAPIClient) throws -> Store {
  let service = BooksApplicationService(
    apiClient: api,
    cache: CacheStore(modelContainer: try makeContainer())
  )
  return Store(
    state: AppState(),
    reducer: appReducer,
    middlewares: [BookListMiddleware(service: service)]
  )
}
