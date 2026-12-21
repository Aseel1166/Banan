import SwiftUI
import SwiftData

@main struct Banan: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.light)
        }
        // ملاحظة لـ شادن / الفريق وقت الدمج:
        // يرجى التأكد من بقاء السطر الخاص بتخزين الجلسات محلياً (HomeSession) داخل التطبيق، وإضافة أي نماذج بيانات جديدة بجانبه عند دمج بقية الصفحات.
        .modelContainer(for: [HomeSession.self, InstructionState.self])
    }
}
