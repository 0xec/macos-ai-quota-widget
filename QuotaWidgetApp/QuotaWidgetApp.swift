import SwiftUI

@main
struct QuotaWidgetApp: App {
    @StateObject private var viewModel = QuotaViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: viewModel)
                .frame(minWidth: 780, minHeight: 500)
        }
        .defaultSize(width: 900, height: 600)
    }
}
