import Foundation
import SwiftData
import Observation

@MainActor
@Observable
final class HomeViewModel {
    private var modelContext: ModelContext?
    var lastSession: HomeSession?
    var errorMessage: String?
    var showQR = false

    func configure(context: ModelContext) {
        self.modelContext = context
        loadLastSession()
    }

    func loadLastSession() {
        guard let modelContext else { return }
        var descriptor = FetchDescriptor<HomeSession>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        descriptor.fetchLimit = 1

        do {
            lastSession = try modelContext.fetch(descriptor).first
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func startSession(method: ConversationMethod) -> HomeSession? {
        guard let modelContext else { return nil }
        let session = HomeSession(method: method)
        modelContext.insert(session)

        do {
            try modelContext.save()
            lastSession = session
            return session
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }

    func openQR() -> HomeSession? {
        let session = startSession(method: .qrCode)
        showQR = session != nil
        return session
    }
}
