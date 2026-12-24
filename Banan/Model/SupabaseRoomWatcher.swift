import Foundation

/// Watches a chat room on the server until the other person joins it.
enum SupabaseRoomWatcher {
    private struct RoomRecord: Decodable {
        let status: String
        let hearingConnected: Bool

        enum CodingKeys: String, CodingKey {
            case status
            case hearingConnected = "hearing_connected"
        }
    }

    /// Waits until the hearing person has joined the room.
    /// Returns `false` if the room ended or the surrounding task was cancelled first.
    static func waitForHearingPerson(in roomID: UUID) async -> Bool {
        while !Task.isCancelled {
            // Temporary connectivity failures are retried on the next poll.
            if let record = try? await fetchRoom(roomID) {
                if record.status == "ended" { return false }
                if record.hearingConnected { return true }
            }
            try? await Task.sleep(for: .milliseconds(500))
        }
        return false
    }

    private static func fetchRoom(_ roomID: UUID) async throws -> RoomRecord? {
        // URL.appending(path:) would percent-encode the "?" of the query string.
        let path = "rest/v1/chat_rooms?id=eq.\(roomID.uuidString)&select=status,hearing_connected"
        guard let url = URL(string: path, relativeTo: SupabaseConfig.url)?.absoluteURL else {
            throw URLError(.badURL)
        }

        var request = URLRequest(url: url)
        request.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(SupabaseConfig.anonKey)", forHTTPHeaderField: "Authorization")
        request.setValue(roomID.uuidString, forHTTPHeaderField: "x-room-id")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse,
              (200..<300).contains(httpResponse.statusCode)
        else {
            throw URLError(.badServerResponse)
        }
        return try JSONDecoder().decode([RoomRecord].self, from: data).first
    }
}
