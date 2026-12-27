//
//  InstructionsViewModel.swift
//  Banan
//
//  Created by rima on 12/07/1448 AH.
//

import Foundation
import SwiftData
import Observation

@MainActor
@Observable
final class InstructionsViewModel {
    private var modelContext: ModelContext?
    private var stateRecord: InstructionState?

    private(set) var hasCompletedInstructions: Bool = false

    // البنود الأربعة بنصوص محدّثة وأيقونات موحدة باللون الأبيض داخل مربعات AZURE
    let items: [InstructionItem] = [
        InstructionItem(
            systemImage: "hand.raised.fill",
            title: "اكتب بالإشارة",
            description: "اختر حروف لغة الإشارة"
        ),
        InstructionItem(
            systemImage: "keyboard",
            title: "اكتب بالعربية",
            description: "ردّ بكيبورد نصي"
        ),
        InstructionItem(
            systemImage: "qrcode",
            title: "امسح رمز QR",
            description: "اربط جهازين بسرعة"
        ),
        InstructionItem(
            systemImage: "iphone.gen3",
            title: "جوال واحد",
            description: "تشاركا الشاشة والكتابة"
        )
    ]

    func configure(context: ModelContext) {
        guard modelContext == nil else { return }
        modelContext = context
        loadOrCreateState()
    }

    func completeInstructions() {
        hasCompletedInstructions = true

        guard let context = modelContext else { return }
        let record = stateRecord ?? fetchOrInsertState(in: context)
        record.hasCompletedInstructions = true
        record.completedAt = .now
        stateRecord = record

        try? context.save()
    }

    private func loadOrCreateState() {
        guard let context = modelContext else { return }
        let record = fetchOrInsertState(in: context)
        stateRecord = record
        hasCompletedInstructions = record.hasCompletedInstructions
    }

    private func fetchOrInsertState(in context: ModelContext) -> InstructionState {
        let targetId = "main_instructions"
        let descriptor = FetchDescriptor<InstructionState>(
            predicate: #Predicate { $0.id == targetId }
        )

        if let existing = try? context.fetch(descriptor).first {
            return existing
        }

        let newRecord = InstructionState(id: targetId, hasCompletedInstructions: false)
        context.insert(newRecord)
        try? context.save()
        return newRecord
    }
}
