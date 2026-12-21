import SwiftUI
import SwiftData

// ملاحظة للفريق:
// يقرأ ContentView حالة إتمام التعليمات محلياً عبر SwiftData (InstructionState).
// في أول فتح للتطبيق يظهر InstructionsView، وبعد الضغط على "التالي" تُحفظ الحالة محلياً وتفتح HomeView مباشرة.

struct ContentView: View {
    @Query(sort: \InstructionState.id) private var states: [InstructionState]

    private var hasCompletedInstructions: Bool {
        states.first?.hasCompletedInstructions ?? false
    }

    var body: some View {
        Group {
            if hasCompletedInstructions {
                HomeView()
            } else {
                InstructionsView()
            }
        }
        .preferredColorScheme(.light)
        .environment(\.layoutDirection, .rightToLeft)
    }
}

#Preview("ContentView - Light / RTL") {
    ContentView()
        .modelContainer(for: [InstructionState.self, HomeSession.self], inMemory: true)
}
