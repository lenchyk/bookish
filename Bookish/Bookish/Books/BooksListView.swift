//
//  BookListView.swift
//  Bookish
//
//  Created by Soroka, Olena on 25.05.2026.
//

import SwiftUI

struct BooksListView: View {
  @Environment(Store.self) private var store
  @Environment(\.booksApplicationService) private var service

  var body: some View {
    NavigationStack {
      content
        .refreshable {
          await store.dispatch(.booksList(.loadFirstPage)).value
        }
        .navigationTitle("Books")
        .task {
          guard case .initial = store.state.booksList else { return }
          await store.dispatch(.booksList(.loadFirstPage)).value
        }
    }
  }

  @ViewBuilder
  private var content: some View {
    switch store.state.booksList {
    case .initial:
      ProgressView("Loading books…")
    case .loading(let showing):
      if let showing, !showing.ids.isEmpty {
        bookList(showing)
      } else {
        ProgressView("Loading books…")
      }
    case .list(let page):
      if page.ids.isEmpty {
        emptyBooks
      } else {
        bookList(page)
      }
    case .failed(let message, let showing):
      if let showing, !showing.ids.isEmpty {
        bookList(showing)
      } else {
        loadFailure(message)
      }
    case .searchResults(_, let ids):
      if ids.isEmpty {
        emptyBooks
      } else {
        bookList(BooksPage(ids: ids, nextPage: nil))
      }
    }
  }

  private var emptyBooks: some View {
    ContentUnavailableView(
      "No books",
      systemImage: "book",
      description: Text("Pull to refresh.")
    )
  }

  private func loadFailure(_ message: String) -> some View {
    ContentUnavailableView {
      Label("Couldn’t load books", systemImage: "wifi.slash")
    } description: {
      Text(message)
    } actions: {
      Button("Retry") {
        store.dispatch(.booksList(.loadFirstPage))
      }
    }
  }

  private func bookList(_ page: BooksPage) -> some View {
    List(books(on: page)) { book in
      NavigationLink {
        bookDetails(for: book)
      } label: {
        BookRowView(book: book)
      }
    }
  }

  @ViewBuilder
  private func bookDetails(for book: Book) -> some View {
    if let service {
      BookDetailsView(
        viewModel: BookDetailsViewModel(
          bookId: book.id,
          service: service,
          onBookChanged: { store.dispatch(.bookUpdated($0)) },
          onBookDeleted: { store.dispatch(.bookDeleted($0)) }
        )
      )
    }
  }

  private func books(on page: BooksPage) -> [Book] {
    page.ids.compactMap { store.state.books.byId[$0] }
  }
}
