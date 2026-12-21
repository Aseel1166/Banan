//
//  HomeSession.swift
//  Banan
//
//  Created by rima on 12/07/1448 AH.
//

import Foundation
import SwiftData

enum ConversationMethod: String, Codable, CaseIterable, Identifiable {
    case qrCode
    case sameDevice

    var id: String { rawValue }
}

@Model
final class HomeSession {
    @Attribute(.unique) var id: UUID
    var createdAt: Date
    var methodRawValue: String

    var method: ConversationMethod {
        ConversationMethod(rawValue: methodRawValue) ?? .qrCode
    }

    init(
        id: UUID = UUID(),
        method: ConversationMethod,
        createdAt: Date = .now
    ) {
        self.id = id
        self.methodRawValue = method.rawValue
        self.createdAt = createdAt
    }
}
