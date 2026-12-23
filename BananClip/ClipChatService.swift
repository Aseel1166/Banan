import Foundation

struct ClipMessage: Identifiable, Decodable {
    let id: UUID
    let text: String
    let sender: String
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case text
        case sender
        case createdAt = "created_at"
    }
}

@MainActor
final class ClipChatService {
    private let roomID: UUID
    private var task: Task<Void, Never>?
    private var lastMessageDate: Date?

    var onMessages: (([ClipMessage]) -> Void)?
    var onEnded: (() -> Void)?

    init(roomID: UUID) {
        self.roomID = roomID
    }

    func start() {
        task = Task { [weak self] in
            guard let self else { return }
            guard await joinRoom() else {
                onEnded?()
                return
            }
            await poll()
        }
    }

    func stop() {
        task?.cancel()
        task = nil
    }

    func send(_ text: String) {
        let payload: [String: Any] = [
            "room_id": roomID.uuidString,
            "text": text,
            "sender": "hearing"
        ]

        Task {
            var request = makeRequest(
                path: "rest/v1/chat_messages",
                method: "POST"
            )
            request.httpBody = try? JSONSerialization.data(withJSONObject: payload)
            request.setValue("return=minimal", forHTTPHeaderField: "Prefer")
            _ = try? await URLSession.shared.data(for: request)
        }
    }

    func end() {
        Task {
            var request = makeRequest(
                path: "rest/v1/chat_rooms?id=eq.\(roomID.uuidString)",
                method: "PATCH"
            )
            request = makeRequest(
                path: "rest/v1/rpc/end_chat_room",
                method: "POST"
            )
            request.httpBody = try? JSONSerialization.data(withJSONObject: [
                "p_room_id": roomID.uuidString
            ])
            _ = try? await URLSession.shared.data(for: request)
            stop()
        }
    }

    private func joinRoom() async -> Bool {
        var request = makeRequest(
            path: "rest/v1/rpc/join_chat_room",
            method: "POST"
        )
        request.httpBody = try? JSONSerialization.data(withJSONObject: [
            "p_room_id": roomID.uuidString,
            "p_role": "hearing"
        ])

        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let httpResponse = response as? HTTPURLResponse,
              (200..<300).contains(httpResponse.statusCode),
              let joined = try? JSONDecoder().decode(Bool.self, from: data)
        else { return false }

        return joined
    }

    private func poll() async {
        while !Task.isCancelled {
            do {
                let roomRequest = makeRequest(
                    path: "rest/v1/chat_rooms?id=eq.\(roomID.uuidString)&select=status",
                    method: "GET"
                )
                let (roomData, _) = try await URLSession.shared.data(for: roomRequest)
                if let rooms = try? JSONDecoder.supabase.decode(
                    [[String: String]].self,
                    from: roomData
                ), rooms.first?["status"] == "ended" {
                    onEnded?()
                    stop()
                    return
                }

                var path = "rest/v1/chat_messages?room_id=eq.\(roomID.uuidString)&sender=eq.deaf&order=created_at.asc"
                if let lastMessageDate {
                    let date = ISO8601DateFormatter().string(from: lastMessageDate)
                    path += "&created_at=gt.\(date)"
                }

                let messageRequest = makeRequest(path: path, method: "GET")
                let (data, _) = try await URLSession.shared.data(for: messageRequest)
                let messages = try JSONDecoder.supabase.decode([ClipMessage].self, from: data)
                if !messages.isEmpty {
                    lastMessageDate = messages.map(\.createdAt).max()
                    onMessages?(messages)
                }
            } catch {
                // Retry on the next polling cycle.
            }

            try? await Task.sleep(for: .seconds(1))
        }
    }

    private func makeRequest(path: String, method: String) -> URLRequest {
        let baseURL = URL(string: "https://keavgwwuxnsvqgkanmcd.supabase.co")!
        var request = URLRequest(url: baseURL.appending(path: path))
        request.httpMethod = method
        request.setValue(
            "sb_publishable_0Pnw9GkXMoWzuOvpMx9Rwg_7MF2wKsf",
            forHTTPHeaderField: "apikey"
        )
        request.setValue(
            "Bearer sb_publishable_0Pnw9GkXMoWzuOvpMx9Rwg_7MF2wKsf",
            forHTTPHeaderField: "Authorization"
        )
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(roomID.uuidString, forHTTPHeaderField: "x-room-id")
        return request
    }
}

private extension JSONDecoder {
    static var supabase: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
