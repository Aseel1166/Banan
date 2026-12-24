import Foundation

@MainActor
final class SupabaseChatService {
    private struct RoomRecord: Decodable {
        let status: String
    }

    private struct MessageRecord: Decodable {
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

    private struct NewMessage: Encodable {
        let id: UUID
        let roomID: UUID
        let text: String
        let sender: String

        enum CodingKeys: String, CodingKey {
            case id
            case roomID = "room_id"
            case text
            case sender
        }
    }

    let roomID: UUID
    let localRole: ChatRole

    var onMessage: ((LiveChatMessage) -> Void)?
    var onPeerLeft: (() -> Void)?
    var onRoomUnavailable: (() -> Void)?

    private var pollingTask: Task<Void, Never>?
    private var lastMessageDate: Date?
    private var hasStarted = false

    init(roomID: UUID, localRole: ChatRole) {
        self.roomID = roomID
        self.localRole = localRole
    }

    func start() {
        guard !hasStarted else { return }
        hasStarted = true

        pollingTask = Task { [weak self] in
            guard let self else { return }
            await self.ensureRoomExists()
            guard await self.joinRoom() else {
                self.onRoomUnavailable?()
                return
            }
            await self.poll()
        }
    }

    func stop() {
        pollingTask?.cancel()
        pollingTask = nil
    }

    func send(text: String, id: UUID) {
        Task {
            let payload = NewMessage(
                id: id,
                roomID: roomID,
                text: text,
                sender: localRole == .deaf ? "deaf" : "hearing"
            )
            _ = try? await request(
                path: "rest/v1/chat_messages",
                method: "POST",
                body: payload
            )
        }
    }

    func end() {
        Task {
            let body = ["p_room_id": roomID.uuidString]
            _ = try? await request(
                path: "rest/v1/rpc/end_chat_room",
                method: "POST",
                body: body
            )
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

    private func ensureRoomExists() async {
        let body = [
            "id": roomID.uuidString,
            "status": "active"
        ]
        _ = try? await request(
            path: "rest/v1/chat_rooms",
            method: "POST",
            body: body,
            headers: ["Prefer": "resolution=ignore-duplicates"]
        )
    }

    private func joinRoom() async -> Bool {
        let body = [
            "p_room_id": roomID.uuidString,
            "p_role": localRole == .deaf ? "deaf" : "hearing",
            "p_client_id": clientID
        ]

        return (try? await request(
            path: "rest/v1/rpc/join_chat_room",
            method: "POST",
            body: body
        )) ?? false
    }

    private func poll() async {
        while !Task.isCancelled {
            do {
                let room: [RoomRecord] = try await request(
                    path: "rest/v1/chat_rooms?id=eq.\(roomID.uuidString)&select=status",
                    method: "GET"
                )

                if room.first?.status == "ended" {
                    onPeerLeft?()
                    stop()
                    return
                }

                var path = "rest/v1/chat_messages?room_id=eq.\(roomID.uuidString)&order=created_at.asc"
                if let lastMessageDate {
                    let date = ISO8601DateFormatter().string(from: lastMessageDate)
                    path += "&created_at=gt.\(date)"
                }

                let records: [MessageRecord] = try await request(
                    path: path,
                    method: "GET"
                )

                for record in records {
                    lastMessageDate = max(lastMessageDate ?? .distantPast, record.createdAt)
                    guard record.sender != (localRole == .deaf ? "deaf" : "hearing"),
                          let sender: ChatRole = record.sender == "deaf" ? .deaf : (
                            record.sender == "hearing" ? .hearing : nil
                          )
                    else { continue }

                    onMessage?(
                        LiveChatMessage(
                            id: record.id,
                            text: record.text,
                            sender: sender
                        )
                    )
                }
            } catch {
                // Temporary connectivity failures are retried on the next poll.
            }

            try? await Task.sleep(for: .seconds(1))
        }
    }

    private func request<Response: Decodable>(
        path: String,
        method: String,
        body: Encodable? = nil,
        headers: [String: String] = [:]
    ) async throws -> Response {
        let data = try await request(path: path, method: method, body: body, headers: headers)
        return try JSONDecoder.supabase.decode(Response.self, from: data)
    }

    private func request(
        path: String,
        method: String,
        body: Encodable? = nil,
        headers: [String: String] = [:]
    ) async throws -> Data {
        // appending(path:) would percent-encode the "?" of the query string.
        guard let url = URL(string: path, relativeTo: SupabaseConfig.url)?.absoluteURL else {
            throw URLError(.badURL)
        }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(SupabaseConfig.anonKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(roomID.uuidString, forHTTPHeaderField: "x-room-id")

        for (key, value) in headers {
            request.setValue(value, forHTTPHeaderField: key)
        }

        if let body {
            request.httpBody = try JSONEncoder.supabase.encode(AnyEncodable(body))
        }

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse,
              (200..<300).contains(httpResponse.statusCode)
        else {
            throw URLError(.badServerResponse)
        }
        return data
    }
}

private struct AnyEncodable: Encodable {
    private let encodeClosure: (Encoder) throws -> Void

    init(_ value: Encodable) {
        encodeClosure = value.encode
    }

    func encode(to encoder: Encoder) throws {
        try encodeClosure(encoder)
    }
}

private extension JSONEncoder {
    static var supabase: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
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
