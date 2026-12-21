//
//  InstructionState.swift
//  Banan
//
//  Created by rima on 12/07/1448 AH.
//

import Foundation
import SwiftData

@Model
final class InstructionState {
    @Attribute(.unique) var id: String
    var hasCompletedInstructions: Bool
    var completedAt: Date?

    init(
        id: String = "main_instructions",
        hasCompletedInstructions: Bool = false,
        completedAt: Date? = nil
    ) {
        self.id = id
        self.hasCompletedInstructions = hasCompletedInstructions
        self.completedAt = completedAt
    }
}

struct InstructionItem: Identifiable {
    let id = UUID()
    let systemImage: String
    let title: String
    let description: String
}
