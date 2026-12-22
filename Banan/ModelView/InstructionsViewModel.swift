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

    // البنود الثلاثة بنصوص محسّنة وأيقونات موحدة باللون الأبيض داخل مربعات AZURE
    let items: [InstructionItem] = [
        InstructionItem(
            systemImage: "hand.raised.fill",
            title: "كيبورد لغة الإشارة العربية",
            description: "اكتب بحروف لغة الإشارة العربية بسهولة مع إكمال تلقائي ذكي للكلمات."
        ),
        InstructionItem(
            systemImage: "keyboard",
            title: "كيبورد نصي للطرف السامع",
            description: "يكتب الطرف السامع رده بلوحة المفاتيح النصية المعتادة."
        ),
        InstructionItem(
            systemImage: "qrcode",
            title: "تواصل مرن عبر رمز QR أو جوال واحد",
            description: "امسح رمز QR للربط بين جهازين، أو تحدثا وجهاً لوجه على جوال واحد."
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
