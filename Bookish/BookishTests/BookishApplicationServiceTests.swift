//
//  BookishApplicationServiceTests.swift
//  BookishTests
//
//  Created by Soroka, Olena on 10.07.2026.
//

import Testing
import Foundation
import SwiftData

@testable import Bookish

final class MockBooksAPIClient: APIClientProtocol {
  var bookToReturn: Book?
  var booksResponseToReturn: BooksResponse?
  var booksResponsesByPage: [Int: BooksResponse] = [:]
  var requestedBookPages: [Int] = []
  var customersToReturn: [Customer] = []
  var ordersResponseToReturn: OrdersResponse?
  var orderToReturn: Order?
  var searchResults: [Book] = []
  var searchedQueries: [String] = []
  var errorToThrow: Error?
  var searchError: Error?
  var deletedIDs: [Book.ID] = []

  func getBook(by id: Book.ID) async throws -> Book {
    if let errorToThrow { throw errorToThrow }
    guard let bookToReturn else {
      throw APIError.httpStatus(404)
    }
    return bookToReturn
  }

  func getBooks(page: Int, limit: Int) async throws -> BooksResponse {
    requestedBookPages.append(page)
    if let errorToThrow { throw errorToThrow }
    guard let response = booksResponsesByPage[page] ?? booksResponseToReturn else {
      throw APIError.httpStatus(500)
    }
    return response
  }

  func updateBook(id: Book.ID, update: BookUpdate) async throws {
    if let errorToThrow { throw errorToThrow }
  }

  func search(query: String) async throws -> [Book] {
    searchedQueries.append(query)
    if let searchError { throw searchError }
    if let errorToThrow { throw errorToThrow }
    return searchResults
  }

  func deleteBook(id: Book.ID) async throws {
    if let errorToThrow { throw errorToThrow }
    deletedIDs.append(id)
  }

  func getCustomers() async throws -> [Customer] {
    if let errorToThrow { throw errorToThrow }
    return customersToReturn
  }

  func getOrders(page: Int, limit: Int) async throws -> OrdersResponse {
    if let errorToThrow { throw errorToThrow }
    guard let ordersResponseToReturn else {
      throw APIError.httpStatus(500)
    }
    return ordersResponseToReturn
  }

  func getOrder(by id: Order.ID) async throws -> Order {
    if let errorToThrow { throw errorToThrow }
    guard let orderToReturn else {
      throw APIError.httpStatus(404)
    }
    return orderToReturn
  }
}

@MainActor
struct BookishApplicationServiceTests {
  @Test
  func `getBook stores a book in cache`() async throws {
    let container = try makeContainer()
    let api = MockBooksAPIClient()
    let expected = sampleBook(id: Book.ID(id: "1"), title: "Swift", price: 25)
    api.bookToReturn = expected

    let sut = BooksApplicationService(
      apiClient: api,
      cache: CacheStore(modelContainer: container)
    )

    _ = try await sut.getBook(by: Book.ID(id: "1"))

    let cached = try await sut.getCachedBook(id: Book.ID(id: "1"))

    #expect(cached?.id == expected.id)
    #expect(cached?.title == expected.title)
    #expect(cached?.authors == expected.authors)
    #expect(cached?.genres == expected.genres)
    #expect(cached?.prices.first?.price == expected.prices.first?.price)
    #expect(cached?.prices.first?.currency == expected.prices.first?.currency)
  }

  @Test
  func `getBooks stores multiple books in cache`() async throws {
    let container = try makeContainer()
    let api = MockBooksAPIClient()

    let books = [
      sampleBook(id: Book.ID(id: "1"), title: "Swift", price: 20),
      sampleBook(id: Book.ID(id: "2"), title: "Clean Code", price: 30, authorName: "Robert Martin")
    ]

    api.booksResponseToReturn = BooksResponse(
      data: books,
      page: 1,
      limit: 50,
      total: 2,
      hasMore: false
    )

    let sut = BooksApplicationService(
      apiClient: api,
      cache: CacheStore(modelContainer: container)
    )

    _ = try await sut.getBooks(page: 1)

    let cachedBooks = try await sut.getCachedBooks(page: 1)

    #expect(cachedBooks.items.count == 2)
    #expect(Set(cachedBooks.items.map(\.id)) == [Book.ID(id: "1"), Book.ID(id: "2")] as Set)
    #expect(cachedBooks.hasMore == false)
  }

  @Test
  func `getBook updates cache`() async throws {
    let container = try makeContainer()
    let api = MockBooksAPIClient()
    let sut = BooksApplicationService(
      apiClient: api,
      cache: CacheStore(modelContainer: container)
    )

    api.bookToReturn = sampleBook(id: Book.ID(id: "1"), title: "Old title", price: 20)
    _ = try await sut.getBook(by: Book.ID(id: "1"))

    api.bookToReturn = sampleBook(id: Book.ID(id: "1"), title: "New title", price: 50)
    _ = try await sut.getBook(by: Book.ID(id: "1"))

    let cached = try await sut.getCachedBook(id: Book.ID(id: "1"))

    #expect(cached?.title == "New title")
    #expect(cached?.prices.first?.price == Decimal(50))

    let allBooks = try await sut.getCachedBooks(page: 1)
    #expect(allBooks.items.count == 1)
  }

  @Test
  func `getBooks falls back to a paged cache`() async throws {
    let container = try makeContainer()
    let api = MockBooksAPIClient()
    let sut = BooksApplicationService(
      apiClient: api,
      cache: CacheStore(modelContainer: container)
    )

    api.booksResponseToReturn = BooksResponse(
      data: [sampleBook(id: Book.ID(id: "1"), title: "Swift", price: 20)],
      page: 1,
      limit: 50,
      total: 1,
      hasMore: false
    )
    _ = try await sut.getBooks(page: 1)

    api.errorToThrow = APIError.httpStatus(500)
    let fallback = try await sut.getBooks(page: 1)

    #expect(fallback.data.count == 1)
    #expect(fallback.data.first?.title == "Swift")
  }

  @Test
  func `search does not persist hits and falls back to cache`() async throws {
    let container = try makeContainer()
    let api = MockBooksAPIClient()
    let sut = BooksApplicationService(
      apiClient: api,
      cache: CacheStore(modelContainer: container)
    )

    api.booksResponseToReturn = BooksResponse(
      data: [sampleBook(id: Book.ID(id: "1"), title: "Swift Programming", price: 20)],
      page: 1,
      limit: 50,
      total: 1,
      hasMore: false
    )
    _ = try await sut.getBooks(page: 1)

    api.searchResults = [sampleBook(id: Book.ID(id: "99"), title: "Transient Search Hit", price: 9)]
    let live = try await sut.search(query: "Transient")
    #expect(live.first?.id == Book.ID(id: "99"))
    #expect(try await sut.getCachedBook(id: Book.ID(id: "99")) == nil)

    api.searchError = APIError.httpStatus(500)
    let cached = try await sut.search(query: "Swift")
    #expect(cached.map(\.id) == [Book.ID(id: "1")])
  }

  @Test
  func `deleteBook removes the row from cache and the book list`() async throws {
    let container = try makeContainer()
    let api = MockBooksAPIClient()
    let book = sampleBook(id: Book.ID(id: "1"), title: "Swift", price: 20)
    api.bookToReturn = book

    let sut = BooksApplicationService(
      apiClient: api,
      cache: CacheStore(modelContainer: container)
    )
    _ = try await sut.getBook(by: Book.ID(id: "1"))

    var state = AppState()
    state.books.byId[book.id] = book
    state.booksList = .list(BooksPage(ids: [book.id], nextPage: nil))
    let store = Store(state: state, reducer: appReducer, middlewares: [])
    let details = BookDetailsViewModel(
      bookId: book.id,
      service: sut,
      onBookDeleted: { store.dispatch(.bookDeleted($0)) }
    )

    await details.deleteBook()

    #expect(api.deletedIDs == [book.id])
    #expect(try await sut.getCachedBook(id: book.id) == nil)
    #expect(store.state.books.byId[book.id] == nil)
    #expect(store.state.booksList == .list(BooksPage(ids: [], nextPage: nil)))
  }

  @Test
  func `saving a book updates the matching list row without reloading`() async throws {
    let container = try makeContainer()
    let api = MockBooksAPIClient()
    let original = sampleBook(id: Book.ID(id: "1"), title: "Swift", price: 20)
    let other = sampleBook(id: Book.ID(id: "2"), title: "Clean Code", price: 30, authorName: "Robert Martin")
    api.bookToReturn = sampleBook(id: Book.ID(id: "1"), title: "Updated Swift", price: 20)

    let sut = BooksApplicationService(
      apiClient: api,
      cache: CacheStore(modelContainer: container)
    )
    var state = AppState()
    state.books.byId = [original.id: original, other.id: other]
    state.booksList = .list(BooksPage(ids: [original.id, other.id], nextPage: nil))
    let store = Store(state: state, reducer: appReducer, middlewares: [])

    let details = BookDetailsViewModel(
      bookId: Book.ID(id: "1"),
      service: sut,
      onBookChanged: { store.dispatch(.bookUpdated($0)) }
    )
    details.title = "Updated Swift"
    details.amount = "3"
    details.publishedYear = "2024"
    details.pagesCount = "200"
    details.typeOfBinding = .paperback
    details.descriptionText = "A sample book"

    await details.save()

    #expect(store.state.books.byId[original.id]?.title == "Updated Swift")
    #expect(store.state.books.byId[other.id]?.title == "Clean Code")
    #expect(store.state.booksList == .list(BooksPage(ids: [original.id, other.id], nextPage: nil)))
  }

  @Test
  func `decodes live book payload with capitalized binding types`() throws {
    let json = """
    {
      "data": [{
        "id": 27408,
        "title": "Winter Shadow",
        "amount": 43,
        "published_year": 1998,
        "pages_count": 550,
        "type_of_binding": "Paperback",
        "description": "A generated description",
        "authors": [{ "id": 26, "name": "Stephen King" }],
        "genres": [{ "id": 8, "name": "Science Fiction" }],
        "prices": [{
          "id": 10006,
          "book_id": 27408,
          "price": "49.08",
          "created_at": "2026-08-17T10:15:58.000Z",
          "currency": {
            "id": 4,
            "name": "British Pound",
            "symbol": "£",
            "code": "GBP"
          }
        }]
      }],
      "page": 1,
      "limit": 1,
      "total": 10001,
      "hasMore": true
    }
    """.data(using: .utf8)!

    let response = try APIJSON.decoder.decode(BooksResponse.self, from: json)
    let book = try #require(response.data.first)

    #expect(book.title == "Winter Shadow")
    #expect(book.typeOfBinding == .paperback)
    #expect(book.prices.first?.price == Decimal(string: "49.08"))
  }

  @Test
  func `decodes kindle and mass market binding types`() throws {
    let json = """
    [
      {
        "id": 1,
        "title": "Kindle Book",
        "amount": 1,
        "published_year": 2020,
        "pages_count": 100,
        "type_of_binding": "Kindle Edition",
        "description": "",
        "authors": [],
        "genres": [],
        "prices": []
      },
      {
        "id": 2,
        "title": "Mass Market Book",
        "amount": 1,
        "published_year": 2020,
        "pages_count": 100,
        "type_of_binding": "Mass Market Paperback",
        "description": "",
        "authors": [],
        "genres": [],
        "prices": []
      }
    ]
    """.data(using: .utf8)!

    let books = try APIJSON.decoder.decode([Book].self, from: json)
    #expect(books.map(\.typeOfBinding) == [.kindleEdition, .massMarketPaperback])
  }

  @Test
  func `decodes book JSON from the new schema`() throws {
    let json = """
    {
      "id": 1,
      "title": "Swift",
      "amount": 4,
      "published_year": 2024,
      "pages_count": 320,
      "type_of_binding": "hardcover",
      "description": "A programming book",
      "authors": [{ "id": 9, "name": "Apple" }],
      "genres": [{ "id": 3, "name": "Programming" }],
      "prices": [{
        "id": 11,
        "book_id": 1,
        "price": "25.50",
        "created_at": "2026-05-23T10:00:00.000Z",
        "currency": {
          "id": 1,
          "name": "US Dollar",
          "symbol": "$",
          "code": "USD"
        }
      }]
    }
    """.data(using: .utf8)!

    let book = try APIJSON.decoder.decode(Book.self, from: json)

    #expect(book.title == "Swift")
    #expect(book.amount == 4)
    #expect(book.publishedYear == 2024)
    #expect(book.pagesCount == 320)
    #expect(book.typeOfBinding == .hardcover)
    #expect(book.authors.first?.name == "Apple")
    #expect(book.genres.first?.name == "Programming")
    #expect(book.prices.first?.price == Decimal(string: "25.50"))
    #expect(book.prices.first?.currency.code == "USD")
    #expect(book.formattedPrice.contains("25.50") || book.formattedPrice.contains("$"))
  }

  @Test
  func `missing price fails decoding instead of becoming zero`() throws {
    let json = """
    {
      "id": 1,
      "title": "Swift",
      "amount": 1,
      "published_year": 2024,
      "pages_count": 100,
      "type_of_binding": "paperback",
      "description": "Incomplete price",
      "authors": [],
      "genres": [],
      "prices": [{
        "id": 11,
        "book_id": 1,
        "price": null,
        "currency": {
          "id": 1,
          "name": "US Dollar",
          "symbol": "$",
          "code": "USD"
        }
      }]
    }
    """.data(using: .utf8)!

    #expect(throws: DecodingError.self) {
      try APIJSON.decoder.decode(Book.self, from: json)
    }
  }

  @Test
  func `primary price uses the first amount`() {
    let usd = Currency(id: Currency.ID(id: "1"), name: "US Dollar", symbol: "$", code: "USD")
    let first = BookPrice(
      id: BookPrice.ID(id: "1"),
      bookId: Book.ID(id: "1"),
      price: Decimal(10),
      currency: usd
    )
    let second = BookPrice(
      id: BookPrice.ID(id: "2"),
      bookId: Book.ID(id: "1"),
      price: Decimal(40),
      currency: usd
    )
    let book = Book(
      id: Book.ID(id: "1"),
      title: "Swift",
      amount: 1,
      publishedYear: 2024,
      pagesCount: 100,
      typeOfBinding: .paperback,
      description: "Sample",
      prices: [first, second]
    )
    #expect(book.primaryPrice?.id == BookPrice.ID(id: "1"))
    #expect(book.primaryPrice?.price == Decimal(10))
  }

  @Test
  func `decodes live orders payload with completed status`() throws {
    let json = """
    {
      "data": [{
        "id": 10,
        "description": "Literature order",
        "total_price": "2958.09",
        "created_at": "2026-08-17T10:19:12.000Z",
        "status": "completed",
        "customer": {
          "id": 2,
          "fullname": "Anna Johnson",
          "email": "anna@example.com",
          "address": "Kyiv, Ukraine",
          "currency": {
            "id": 1,
            "name": "Ukrainian Hryvnia",
            "symbol": "₴",
            "code": "UAH"
          }
        },
        "currency": {
          "id": 1,
          "name": "Ukrainian Hryvnia",
          "symbol": "₴",
          "code": "UAH"
        },
        "items": []
      }],
      "page": 1,
      "limit": 50,
      "total": 10,
      "hasMore": false
    }
    """.data(using: .utf8)!

    let response = try APIJSON.decoder.decode(OrdersResponse.self, from: json)
    let order = try #require(response.data.first)

    #expect(order.status == .completed)
    #expect(order.totalPrice == Decimal(string: "2958.09"))
    #expect(order.items.isEmpty)
  }

  @Test
  func `decodes order using order currency not customer currency`() throws {
    let json = """
    {
      "id": 7,
      "description": "Gift order",
      "total_price": "40.00",
      "created_at": "2026-05-23T10:00:00.000Z",
      "status": "paid",
      "customer": {
        "id": 2,
        "fullname": "Ada Lovelace",
        "email": "ada@example.com",
        "address": "London",
        "currency": {
          "id": 2,
          "name": "Euro",
          "symbol": "€",
          "code": "EUR"
        }
      },
      "currency": {
        "id": 1,
        "name": "US Dollar",
        "symbol": "$",
        "code": "USD"
      },
      "items": [{
        "id": 15,
        "book_id": 1,
        "amount": 2,
        "unit_price": "20.00",
        "book": {
          "id": 1,
          "title": "Swift",
          "amount": 3,
          "published_year": 2024,
          "pages_count": 200,
          "type_of_binding": "paperback",
          "description": "A sample book",
          "authors": [],
          "genres": [],
          "prices": []
        }
      }]
    }
    """.data(using: .utf8)!

    let order = try APIJSON.decoder.decode(Order.self, from: json)

    #expect(order.currency.code == "USD")
    #expect(order.customer.currency.code == "EUR")
    #expect(order.totalPrice == Decimal(string: "40.00"))
    #expect(order.computedTotal == Decimal(string: "40.00"))
    #expect(order.items.first?.amount == 2)
    #expect(order.status == .paid)
    #expect(order.formattedTotal.contains("$") || order.formattedTotal.contains("40"))
  }

  @Test
  func `order item uses unit price from the payload`() throws {
    let json = """
    {
      "id": 8,
      "description": "Currency check",
      "total_price": "40.00",
      "created_at": "2026-05-23T10:00:00.000Z",
      "status": "paid",
      "currency": {
        "id": 1,
        "name": "US Dollar",
        "symbol": "$",
        "code": "USD"
      },
      "customer": {
        "id": 2,
        "fullname": "Ada Lovelace",
        "currency": {
          "id": 2,
          "name": "Euro",
          "symbol": "€",
          "code": "EUR"
        }
      },
      "items": [{
        "id": 15,
        "book_id": 1,
        "amount": 2,
        "unit_price": "20.00",
        "book": {
          "id": 1,
          "title": "Swift",
          "amount": 3,
          "published_year": 2024,
          "pages_count": 200,
          "type_of_binding": "paperback",
          "description": "A sample book",
          "authors": [],
          "genres": [],
          "prices": [
            {
              "id": 21,
              "book_id": 1,
              "price": "18.00",
              "currency": { "id": 2, "name": "Euro", "symbol": "€", "code": "EUR" }
            },
            {
              "id": 22,
              "book_id": 1,
              "price": "20.00",
              "currency": { "id": 1, "name": "US Dollar", "symbol": "$", "code": "USD" }
            }
          ]
        }
      }]
    }
    """.data(using: .utf8)!

    let order = try APIJSON.decoder.decode(Order.self, from: json)
    let item = try #require(order.items.first)

    #expect(item.unitPrice == Decimal(string: "20.00"))
    #expect(item.lineTotal() == Decimal(string: "40.00"))
    #expect(order.computedTotal == Decimal(string: "40.00"))
    #expect(order.totalPrice == Decimal(string: "40.00"))
    #expect(item.formattedUnitPrice(currency: order.currency).contains("20") || item.formattedUnitPrice(currency: order.currency).contains("$"))
  }

  @Test
  func `getOrders caches order summaries without wiping detail items`() async throws {
    let container = try makeContainer()
    let api = MockBooksAPIClient()

    let usd = Currency(id: Currency.ID(id: "1"), name: "US Dollar", symbol: "$", code: "USD")
    let detailed = Order(
      id: Order.ID(id: "7"),
      customer: Customer(
        id: Customer.ID(id: "2"),
        fullname: "Ada Lovelace",
        email: "ada@example.com",
        address: "London",
        currency: usd
      ),
      currency: usd,
      description: "Gift order",
      totalPrice: Decimal(40),
      createdAt: Date(timeIntervalSince1970: 1_700_000_000),
      status: .paid,
      items: [
        OrderItem(
          id: OrderItem.ID(id: "15"),
          bookId: Book.ID(id: "1"),
          book: sampleBook(id: Book.ID(id: "1"), title: "Swift", price: 20),
          amount: 2,
          unitPrice: Decimal(20)
        )
      ]
    )
    let summary = Order(
      id: Order.ID(id: "7"),
      customer: detailed.customer,
      currency: usd,
      description: "Gift order",
      totalPrice: Decimal(40),
      createdAt: Date(timeIntervalSince1970: 1_700_000_000),
      status: .paid,
      items: []
    )

    api.orderToReturn = detailed
    api.ordersResponseToReturn = OrdersResponse(
      data: [summary],
      page: 1,
      limit: 50,
      total: 1,
      hasMore: false
    )

    let sut = BooksApplicationService(
      apiClient: api,
      cache: CacheStore(modelContainer: container)
    )

    _ = try await sut.getOrder(by: Order.ID(id: "7"))

    let orders = try await sut.getOrders()
    #expect(orders.count == 1)
    #expect(orders.first?.items.isEmpty == true)

    api.errorToThrow = APIError.httpStatus(500)
    let cached = try await sut.getOrder(by: Order.ID(id: "7"))
    #expect(cached.customer.fullname == "Ada Lovelace")
    #expect(cached.items.count == 1)
    #expect(cached.items.first?.unitPrice == Decimal(20))
  }

  @Test
  func `getOrder returns the remote order without requiring a cache round trip`() async throws {
    let container = try makeContainer()
    let api = MockBooksAPIClient()
    let usd = Currency(id: Currency.ID(id: "1"), name: "US Dollar", symbol: "$", code: "USD")
    let order = Order(
      id: Order.ID(id: "9"),
      customer: Customer(
        id: Customer.ID(id: "2"),
        fullname: "Ada Lovelace",
        email: "ada@example.com",
        address: "London",
        currency: usd
      ),
      currency: usd,
      description: "Direct fetch",
      totalPrice: Decimal(18),
      createdAt: Date(timeIntervalSince1970: 1_700_000_000),
      status: .paid,
      items: [
        OrderItem(
          id: OrderItem.ID(id: "21"),
          bookId: Book.ID(id: "1"),
          book: sampleBook(id: Book.ID(id: "1"), title: "Swift", price: 18),
          amount: 1,
          unitPrice: Decimal(18)
        )
      ]
    )

    api.orderToReturn = order

    let sut = BooksApplicationService(
      apiClient: api,
      cache: CacheStore(modelContainer: container)
    )

    let loaded = try await sut.getOrder(by: Order.ID(id: "9"))
    #expect(loaded.id == Order.ID(id: "9"))
    #expect(loaded.items.count == 1)
    #expect(loaded.formattedTotal.contains("18") || loaded.currency.code == "USD")
  }
}

func makeContainer() throws -> ModelContainer {
  let configuration = ModelConfiguration(
    schema: Persistence.schema,
    isStoredInMemoryOnly: true
  )

  return try ModelContainer(
    for: Persistence.schema,
    configurations: configuration
  )
}

func sampleBook(
  id: Book.ID,
  title: String,
  price: Decimal,
  authorName: String = "Apple"
) -> Book {
  let usd = Currency(id: Currency.ID(id: "1"), name: "US Dollar", symbol: "$", code: "USD")
  return Book(
    id: id,
    title: title,
    amount: 3,
    publishedYear: 2024,
    pagesCount: 200,
    typeOfBinding: .paperback,
    description: "A sample book",
    authors: [Author(id: Author.ID(id: "9"), name: authorName)],
    genres: [Genre(id: Genre.ID(id: "3"), name: "Programming")],
    prices: [
      BookPrice(
        id: BookPrice.ID(id: "\(id.id)0"),
        bookId: id,
        price: price,
        currency: usd
      )
    ]
  )
}
