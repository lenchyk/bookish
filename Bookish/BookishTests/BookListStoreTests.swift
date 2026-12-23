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

    await store.dispatch(.booksList(.refresh)).value

    #expect(store.state.books.byId[book.id] == book)
    #expect(store.state.booksList == .list(BooksPage(ids: [book.id], nextPage: 2)))
  }

  @Test
  func `a failed first load records the error`() async throws {
    let api = MockBooksAPIClient()
    let error = APIError.httpStatus(500)
    api.errorToThrow = error
    let store = try makeBookListStore(api: api)

    await store.dispatch(.booksList(.refresh)).value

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
    await store.dispatch(.booksList(.refresh)).value

    api.booksResponseToReturn = BooksResponse(
      data: [sampleBook(id: id, title: "Updated Swift", price: 22)],
      page: 1,
      limit: 50,
      total: 1,
      hasMore: false
    )
    await store.dispatch(.booksList(.refresh)).value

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
    await store.dispatch(.booksList(.refresh)).value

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
    await store.dispatch(.booksList(.refresh)).value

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
    await store.dispatch(.booksList(.refresh)).value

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
    await store.dispatch(.booksList(.refresh)).value

    let error = APIError.httpStatus(500)
    api.errorToThrow = error
    await store.dispatch(.booksList(.loadNextPage)).value

    let pageOne = BooksPage(ids: [one.id], nextPage: 2)
    #expect(store.state.booksList == .failed(message: error.localizedDescription, showing: pageOne))

    api.errorToThrow = nil
    await store.dispatch(.booksList(.loadNextPage)).value

    #expect(store.state.booksList == .list(BooksPage(ids: [one.id, two.id], nextPage: nil)))
  }

  @Test
  func `typing a third character searches and shows the matching books`() async throws {
    let hit = sampleBook(id: Book.ID(id: "7"), title: "Swift in Depth", price: 25)
    let api = MockBooksAPIClient()
    api.searchResults = [hit]
    let store = try makeBookListStore(api: api)

    await store.dispatch(.booksList(.queryChanged("Sw"))).value
    #expect(api.searchedQueries.isEmpty)

    let search = store.dispatch(.booksList(.queryChanged(" Swi ")))
    #expect(store.state.booksList == .loading(showing: nil))
    await search.value

    #expect(api.searchedQueries == ["Swi"])
    #expect(store.state.booksList == .searchResults(query: "Swi", ids: [hit.id]))
    #expect(store.state.books.byId[hit.id] == hit)
  }

  @Test
  func `rapid typing shows only the latest query's results`() async throws {
    let hit = sampleBook(id: Book.ID(id: "7"), title: "Swift in Depth", price: 25)
    let api = MockBooksAPIClient()
    api.searchResults = [hit]
    var sleeps = 0
    let store = try makeBookListStore(api: api) { _ in
      sleeps += 1
      if sleeps == 1 {
        try await Task.sleep(for: .seconds(60))
      }
    }

    let first = store.dispatch(.booksList(.queryChanged("Swi")))
    await store.dispatch(.booksList(.queryChanged("Swif"))).value
    await first.value

    #expect(api.searchedQueries == ["Swif"])
    #expect(store.state.booksList == .searchResults(query: "Swif", ids: [hit.id]))
  }

  @Test
  func `a failed search records the error`() async throws {
    let api = MockBooksAPIClient()
    let error = APIError.httpStatus(500)
    api.searchError = error
    let store = try makeBookListStore(api: api)

    await store.dispatch(.booksList(.queryChanged("Swift"))).value

    #expect(store.state.booksList == .failed(message: error.localizedDescription, showing: nil))
  }

  @Test
  func `an offline search falls back to cached books`() async throws {
    let cached = sampleBook(id: Book.ID(id: "1"), title: "Swift Programming", price: 20)
    let api = MockBooksAPIClient()
    api.booksResponseToReturn = BooksResponse(
      data: [cached],
      page: 1,
      limit: 50,
      total: 1,
      hasMore: false
    )
    let store = try makeBookListStore(api: api)
    await store.dispatch(.booksList(.refresh)).value

    api.searchError = APIError.httpStatus(500)
    await store.dispatch(.booksList(.queryChanged("Swift"))).value

    #expect(store.state.booksList == .searchResults(query: "Swift", ids: [cached.id]))
  }

  @Test
  func `refreshing in search mode runs the search again`() async throws {
    let first = sampleBook(id: Book.ID(id: "1"), title: "Swift", price: 20)
    let second = sampleBook(id: Book.ID(id: "2"), title: "Swift Again", price: 30)
    let api = MockBooksAPIClient()
    api.searchResults = [first]
    let store = try makeBookListStore(api: api)
    await store.dispatch(.booksList(.queryChanged("Swift"))).value

    api.searchResults = [second]
    let refresh = store.dispatch(.booksList(.refresh))
    #expect(store.state.booksList == .loading(showing: nil))
    await refresh.value

    #expect(api.searchedQueries == ["Swift", "Swift"])
    #expect(api.requestedBookPages.isEmpty)
    #expect(store.state.booksList == .searchResults(query: "Swift", ids: [second.id]))
  }

  @Test
  func `deleting below three characters reloads the book list from page 1`() async throws {
    let one = sampleBook(id: Book.ID(id: "1"), title: "Swift", price: 20)
    let two = sampleBook(id: Book.ID(id: "2"), title: "Clean Code", price: 30)
    let hit = sampleBook(id: Book.ID(id: "7"), title: "Swift in Depth", price: 25)
    let api = MockBooksAPIClient()
    api.booksResponsesByPage = [
      1: BooksResponse(data: [one], page: 1, limit: 50, total: 2, hasMore: true),
      2: BooksResponse(data: [two], page: 2, limit: 50, total: 2, hasMore: false)
    ]
    api.searchResults = [hit]
    let store = try makeBookListStore(api: api)
    await store.dispatch(.booksList(.refresh)).value
    await store.dispatch(.booksList(.loadNextPage)).value
    await store.dispatch(.booksList(.queryChanged("Swi"))).value

    let leave = store.dispatch(.booksList(.queryChanged("Sw")))
    #expect(store.state.booksList == .loading(showing: nil))
    await leave.value

    #expect(api.requestedBookPages == [1, 2, 1])
    #expect(store.state.booksList == .list(BooksPage(ids: [one.id], nextPage: 2)))
  }
}

@MainActor
private func makeBookListStore(
  api: MockBooksAPIClient,
  sleep: @escaping (Duration) async throws -> Void = { _ in }
) throws -> Store {
  let service = BooksApplicationService(
    apiClient: api,
    cache: CacheStore(modelContainer: try makeContainer())
  )
  return Store(
    state: .initial,
    reducer: reducer(state:action:),
    middlewares: [BookListMiddleware(service: service, sleep: sleep)]
  )
}
