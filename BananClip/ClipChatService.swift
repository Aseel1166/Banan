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

    /// Stable per-room id for this device, so rejoining the room is accepted.
    private var clientID: String {
        let key = "banan.client.\(roomID.uuidString)"
        if let saved = UserDefaults.standard.string(forKey: key) { return saved }
        let created = UUID().uuidString
        UserDefaults.standard.set(created, forKey: key)
        return created
    }

    private func joinRoom() async -> Bool {
        var request = makeRequest(
            path: "rest/v1/rpc/join_chat_room",
            method: "POST"
        )
        request.httpBody = try? JSONSerialization.data(withJSONObject: [
            "p_room_id": roomID.uuidString,
            "p_role": "hearing",
            "p_client_id": clientID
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
        let baseURL = URL(string: "https://xofhvncvqwkcpkmwuerq.supabase.co")!
        // appending(path:) would percent-encode the "?" of the query string.
        let url = URL(string: path, relativeTo: baseURL)?.absoluteURL ?? baseURL
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue(
            "sb_publishable_KciXUyaGrOoW8ZkwYkBnkQ_itRO62EH",
            forHTTPHeaderField: "apikey"
        )
        request.setValue(
            "Bearer sb_publishable_KciXUyaGrOoW8ZkwYkBnkQ_itRO62EH",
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
        // Supabase returns fractional seconds (e.g. 2026-12-24T12:31:31.802938+00:00),
        // which the built-in .iso8601 strategy rejects.
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let value = try container.decode(String.self)

            let withFraction = ISO8601DateFormatter()
            withFraction.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let date = withFraction.date(from: value) ?? ISO8601DateFormatter().date(from: value) {
                return date
            }
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Invalid ISO 8601 date: \(value)"
            )
        }
        return decoder
    }
}
