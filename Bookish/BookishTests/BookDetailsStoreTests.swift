//
//  BookDetailsStoreTests.swift
//  BookishTests
//

import Foundation
import Testing
@testable import Bookish

@MainActor
struct BookDetailsStoreTests {
  @Test
  func `opening a book loads it into the entity table`() async throws {
    let book = sampleBook(id: Book.ID(id: "1"), title: "Swift", price: 20)
    let api = MockBooksAPIClient()
    api.bookToReturn = book
    let store = try makeBookDetailsStore(api: api)

    let load = store.dispatch(.bookDetails(.load(book.id)))
    #expect(store.state.bookDetails == .loading(book.id))
    await load.value

    #expect(store.state.bookDetails == .loaded(book.id))
    #expect(store.state.books.byId[book.id] == book)
  }

  @Test
  func `a book that fails to load records the error`() async throws {
    let id = Book.ID(id: "1")
    let api = MockBooksAPIClient()
    let error = APIError.httpStatus(500)
    api.errorToThrow = error
    let store = try makeBookDetailsStore(api: api)

    await store.dispatch(.bookDetails(.load(id))).value

    #expect(store.state.bookDetails == .failed(id, message: error.localizedDescription))
  }

  @Test
  func `saving a book updates the matching list row without reloading`() async throws {
    let original = sampleBook(id: Book.ID(id: "1"), title: "Swift", price: 20)
    let other = sampleBook(id: Book.ID(id: "2"), title: "Clean Code", price: 30, authorName: "Robert Martin")
    let api = MockBooksAPIClient()
    api.bookToReturn = sampleBook(id: original.id, title: "Updated Swift", price: 20)
    var state = AppState()
    state.books.byId = [original.id: original, other.id: other]
    state.booksList = .list(BooksPage(ids: [original.id, other.id], nextPage: nil))
    state.bookDetails = .loaded(original.id)
    let store = try makeBookDetailsStore(api: api, state: state)

    let save = store.dispatch(.bookDetails(.save(original.id, sampleUpdate(title: "Updated Swift"))))
    #expect(store.state.bookDetails == .saving(original.id))
    await save.value

    #expect(store.state.bookDetails == .loaded(original.id))
    #expect(store.state.books.byId[original.id]?.title == "Updated Swift")
    #expect(store.state.books.byId[other.id]?.title == "Clean Code")
    #expect(store.state.booksList == .list(BooksPage(ids: [original.id, other.id], nextPage: nil)))
    #expect(api.requestedBookPages.isEmpty)
  }

  @Test
  func `a failed save records the error and keeps the stored book`() async throws {
    let book = sampleBook(id: Book.ID(id: "1"), title: "Swift", price: 20)
    let api = MockBooksAPIClient()
    let error = APIError.httpStatus(500)
    api.errorToThrow = error
    var state = AppState()
    state.books.byId = [book.id: book]
    state.bookDetails = .loaded(book.id)
    let store = try makeBookDetailsStore(api: api, state: state)

    await store.dispatch(.bookDetails(.save(book.id, sampleUpdate(title: "Updated Swift")))).value

    #expect(store.state.bookDetails == .failed(book.id, message: error.localizedDescription))
    #expect(store.state.books.byId[book.id] == book)
  }

  @Test
  func `deleting a book removes it from the cache, the entity table and the book list`() async throws {
    let book = sampleBook(id: Book.ID(id: "1"), title: "Swift", price: 20)
    let other = sampleBook(id: Book.ID(id: "2"), title: "Clean Code", price: 30)
    let api = MockBooksAPIClient()
    api.bookToReturn = book
    let service = try makeService(api: api)
    var state = AppState()
    state.books.byId = [book.id: book, other.id: other]
    state.booksList = .list(BooksPage(ids: [book.id, other.id], nextPage: nil))
    let store = makeBookDetailsStore(service: service, state: state)
    await store.dispatch(.bookDetails(.load(book.id))).value

    let delete = store.dispatch(.bookDetails(.delete(book.id)))
    #expect(store.state.bookDetails == .deleting(book.id))
    await delete.value

    #expect(store.state.bookDetails == .deleted(book.id))
    #expect(api.deletedIDs == [book.id])
    #expect(try await service.getCachedBook(id: book.id) == nil)
    #expect(store.state.books.byId[book.id] == nil)
    #expect(store.state.books.byId[other.id] == other)
    #expect(store.state.booksList == .list(BooksPage(ids: [other.id], nextPage: nil)))
  }

  @Test
  func `a second delete while one is in flight makes no extra request`() async throws {
    let book = sampleBook(id: Book.ID(id: "1"), title: "Swift", price: 20)
    let api = MockBooksAPIClient()
    var state = AppState()
    state.books.byId = [book.id: book]
    state.bookDetails = .loaded(book.id)
    let store = try makeBookDetailsStore(api: api, state: state)

    let first = store.dispatch(.bookDetails(.delete(book.id)))
    let second = store.dispatch(.bookDetails(.delete(book.id)))
    await first.value
    await second.value

    #expect(api.deletedIDs == [book.id])
    #expect(store.state.bookDetails == .deleted(book.id))
  }

  @Test
  func `a failed delete records the error and keeps the book`() async throws {
    let book = sampleBook(id: Book.ID(id: "1"), title: "Swift", price: 20)
    let api = MockBooksAPIClient()
    let error = APIError.httpStatus(500)
    api.errorToThrow = error
    var state = AppState()
    state.books.byId = [book.id: book]
    state.booksList = .list(BooksPage(ids: [book.id], nextPage: nil))
    state.bookDetails = .loaded(book.id)
    let store = try makeBookDetailsStore(api: api, state: state)

    await store.dispatch(.bookDetails(.delete(book.id))).value

    #expect(store.state.bookDetails == .failed(book.id, message: error.localizedDescription))
    #expect(store.state.books.byId[book.id] == book)
    #expect(store.state.booksList == .list(BooksPage(ids: [book.id], nextPage: nil)))
  }
}

func sampleUpdate(title: String) -> BookUpdate {
  BookUpdate(
    title: title,
    amount: 3,
    publishedYear: 2024,
    pagesCount: 200,
    typeOfBinding: .paperback,
    description: "A sample book"
  )
}

private func makeService(api: MockBooksAPIClient) throws -> BooksApplicationService {
  BooksApplicationService(
    apiClient: api,
    cache: CacheStore(modelContainer: try makeContainer())
  )
}

@MainActor
private func makeBookDetailsStore(
  api: MockBooksAPIClient,
  state: AppState = AppState()
) throws -> Store {
  makeBookDetailsStore(service: try makeService(api: api), state: state)
}

@MainActor
private func makeBookDetailsStore(
  service: BooksApplicationService,
  state: AppState
) -> Store {
  Store(
    state: state,
    reducer: appReducer,
    middlewares: [BookDetailsMiddleware(service: service)]
  )
}
