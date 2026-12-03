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
          await store.dispatch(.booksList(.refresh)).value
        }
        .navigationTitle("Books")
        .task {
          guard case .initial = store.state.booksList else { return }
          await store.dispatch(.booksList(.refresh)).value
        }
        .searchable(text: searchQuery, prompt: "Search for a book...")
    }
  }

  private var searchQuery: Binding<String> {
    Binding(
      get: { store.state.searchQuery },
      set: { store.dispatch(.booksList(.queryChanged($0))) }
    )
  }

  private static let prefetchThreshold = 5

  @ViewBuilder
  private var content: some View {
    let booksList = store.state.booksList
    if let page = shownPage(booksList), !page.ids.isEmpty {
      bookList(page, booksList: booksList)
    } else {
      switch booksList {
      case .initial, .loading:
        ProgressView("Loading books…")
      case .list, .searchResults:
        emptyBooks
      case .failed(let message, _):
        loadFailure(message)
      }
    }
  }

  private func shownPage(_ booksList: BooksList) -> BooksPage? {
    if case .searchResults(_, let ids) = booksList {
      return BooksPage(ids: ids, nextPage: nil)
    }
    return booksList.visiblePage
  }

  private var emptyBooks: some View {
    ContentUnavailableView(
      "No books",
      systemImage: "book",
      description: Text("Pull to refresh or try a different search.")
    )
  }

  private func loadFailure(_ message: String) -> some View {
    ContentUnavailableView {
      Label("Couldn’t load books", systemImage: "wifi.slash")
    } description: {
      Text(message)
    } actions: {
      Button("Retry") {
        store.dispatch(.booksList(.refresh))
      }
    }
  }

  private func bookList(_ page: BooksPage, booksList: BooksList) -> some View {
    let books = books(on: page)
    return List {
      ForEach(books) { book in
        NavigationLink {
          bookDetails(for: book)
        } label: {
          BookRowView(book: book)
        }
        .onAppear {
          loadNextPageIfNeeded(reaching: book, in: books, page: page)
        }
      }
      if case .loading = booksList, page.nextPage != nil {
        ProgressView()
          .frame(maxWidth: .infinity)
      }
    }
    .safeAreaInset(edge: .bottom) {
      if case .failed(let message, _) = booksList {
        nextPageFailure(message, page: page)
      }
    }
  }

  private func nextPageFailure(_ message: String, page: BooksPage) -> some View {
    HStack {
      Label(message, systemImage: "exclamationmark.triangle")
        .font(.footnote)
      Spacer()
      Button("Retry") {
        store.dispatch(.booksList(page.nextPage == nil ? .refresh : .loadNextPage))
      }
    }
    .padding()
    .background(.regularMaterial)
  }

  private func loadNextPageIfNeeded(reaching book: Book, in books: [Book], page: BooksPage) {
    guard page.nextPage != nil,
          books.suffix(Self.prefetchThreshold).contains(where: { $0.id == book.id })
    else { return }
    store.dispatch(.booksList(.loadNextPage))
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
