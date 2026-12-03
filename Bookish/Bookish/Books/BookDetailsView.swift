//
//  BookDetailsView.swift
//  Bookish
//
//  Created by Soroka, Olena on 25.05.2026.
//

import SwiftUI

struct BookDetailsView: View {
  let bookId: Book.ID

  @Environment(Store.self) private var store
  @Environment(\.dismiss) private var dismiss
  @State private var title = ""
  @State private var amount = ""
  @State private var publishedYear = ""
  @State private var pagesCount = ""
  @State private var typeOfBinding: BindingType = .paperback
  @State private var descriptionText = ""
  @State private var validationMessage: String?
  @State private var showDeleteConfirm = false

  private var details: BookDetails {
    let details = store.state.bookDetails
    return details.bookId == bookId ? details : .initial
  }

  private var book: Book? {
    store.state.books.byId[bookId]
  }

  private var canEdit: Bool {
    switch details {
    case .loaded, .failed:
      true
    case .initial, .loading, .saving, .deleting, .deleted:
      false
    }
  }

  var body: some View {
    Form {
      if case .failed(_, let message) = details {
        Section {
          Text(message)
            .foregroundStyle(.red)
        }
      }

      if case .loading = details {
        Section {
          ProgressView("Loading book…")
            .frame(maxWidth: .infinity)
        }
      }

      Section {
        TextField("Title", text: $title)
        TextField("Stock amount", text: $amount)
          .keyboardType(.numberPad)
        TextField("Published year", text: $publishedYear)
          .keyboardType(.numberPad)
        TextField("Page count", text: $pagesCount)
          .keyboardType(.numberPad)
        Picker("Binding type", selection: $typeOfBinding) {
          ForEach(BindingType.allCases, id: \.self) { binding in
            Text(binding.displayName).tag(binding)
          }
        }
        TextField("Description", text: $descriptionText, axis: .vertical)
          .lineLimit(3...8)
      } header: {
        Text("Book")
      } footer: {
        if let validationMessage {
          Text(validationMessage)
            .foregroundStyle(.red)
        }
      }
      .disabled(!canEdit)

      if let book {
        Section("Authors") {
          if book.authors.isEmpty {
            Text("No authors listed")
              .foregroundStyle(.secondary)
          } else {
            ForEach(book.authors) { author in
              Text(author.name)
            }
          }
        }

        Section("Genres") {
          if book.genres.isEmpty {
            Text("No genres listed")
              .foregroundStyle(.secondary)
          } else {
            ForEach(book.genres) { genre in
              Text(genre.name)
            }
          }
        }

        Section("Prices") {
          if book.prices.isEmpty {
            Text("Price unavailable")
              .foregroundStyle(.secondary)
          } else {
            ForEach(book.prices) { price in
              HStack {
                Text(price.formatted)
                Spacer()
                Text(price.currency.code)
                  .foregroundStyle(.secondary)
              }
            }
          }
        }
      }
    }
    .navigationTitle("Details")
    .toolbar {
      ToolbarItem(placement: .topBarTrailing) {
        if case .saving = details {
          ProgressView()
        } else {
          Button("Save", action: save)
            .disabled(!canEdit)
        }
      }

      ToolbarItem(placement: .topBarTrailing) {
        Button("Delete", role: .destructive) {
          showDeleteConfirm = true
        }
        .disabled(!canEdit)
      }
    }
    .alert("Delete this book?", isPresented: $showDeleteConfirm) {
      Button("Delete", role: .destructive) {
        store.dispatch(.bookDetails(.delete(bookId)))
      }
      Button("Cancel", role: .cancel) {}
    } message: {
      Text("This cannot be undone.")
    }
    .task {
      store.dispatch(.bookDetails(.load(bookId)))
    }
    .onChange(of: details) { _, details in
      switch details {
      case .loaded:
        fillFields()
      case .deleted:
        dismiss()
      case .initial, .loading, .saving, .deleting, .failed:
        break
      }
    }
  }

  private func save() {
    guard
      let amountValue = Int(amount),
      let publishedYearValue = Int(publishedYear),
      let pagesCountValue = Int(pagesCount)
    else {
      validationMessage = "Stock amount, published year and page count must be whole numbers."
      return
    }
    validationMessage = nil
    store.dispatch(
      .bookDetails(
        .save(
          bookId,
          BookUpdate(
            title: title,
            amount: amountValue,
            publishedYear: publishedYearValue,
            pagesCount: pagesCountValue,
            typeOfBinding: typeOfBinding,
            description: descriptionText
          )
        )
      )
    )
  }

  private func fillFields() {
    guard let book else { return }
    title = book.title
    amount = String(book.amount)
    publishedYear = String(book.publishedYear)
    pagesCount = String(book.pagesCount)
    typeOfBinding = book.typeOfBinding
    descriptionText = book.description
  }
}
