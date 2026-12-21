import SwiftUI
import SwiftData

struct ContentView: View {
    var body: some View {
        HomeView()
    }
}

// تنبيه: تمت إضافة Preview للمعاينة السريعة فقط بناءً على تفويضك الدائم
#Preview {
    ContentView()
        .modelContainer(for: HomeSession.self, inMemory: true)
}
