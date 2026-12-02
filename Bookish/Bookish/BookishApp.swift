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
  private let service: BooksApplicationService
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
    self.service = service
    store = Store(
      state: AppState(),
      reducer: appReducer,
      middlewares: [BookListMiddleware(service: service)]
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
      .environment(\.booksApplicationService, service)
    }
    .modelContext(sharedModelContainer.mainContext)
  }
}
