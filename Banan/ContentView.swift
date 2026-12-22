import SwiftUI

struct ContentView: View {
    // Temporary: shows the chat screen until the home page is ready.
    @State private var viewModel = ChatViewModel(mode: .onePhone)

    var body: some View {
        ChatView(viewModel: viewModel)
    }
}

#Preview {
    ContentView()
}
