//
//  BookishApp.swift
//  Bookish
//
//  Created by Soroka, Olena on 07.05.2026.
//

import SwiftUI
import SwiftData

@main
struct BookishApp: App {
  private let sharedModelContainer: ModelContainer
  private let store: Store
  private let ordersViewModel: OrdersListViewModel
  private let customersViewModel: CustomersListViewModel

  init() {
    let container = Persistence.makeContainer()
    sharedModelContainer = container
    let service = BooksApplicationService(
      apiClient: APIClient(),
      cache: CacheStore(modelContainer: container)
    )
    store = Store(
      state: .initial,
      reducer: reducer(state:action:),
      middlewares: [
        BookListMiddleware(service: service),
        BookDetailsMiddleware(service: service)
      ]
    )
    ordersViewModel = OrdersListViewModel(service: service)
    customersViewModel = CustomersListViewModel(service: service)
  }

  var body: some Scene {
    WindowGroup {
      TabView {
        BooksListView()
          .tabItem {
            Label("Books", systemImage: "book")
          }

        OrdersListView(viewModel: ordersViewModel)
          .tabItem {
            Label("Orders", systemImage: "shippingbox")
          }

        CustomersListView(viewModel: customersViewModel)
          .tabItem {
            Label("Customers", systemImage: "person.2")
          }
      }
      .environment(store)
    }
    .modelContext(sharedModelContainer.mainContext)
  }
}
