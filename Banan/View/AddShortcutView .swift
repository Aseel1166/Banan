//
//  AddShortcutView 2.swift
//  Banan
//
//  Created by Dhay Bandar  on 21/12/2026.
//


import SwiftUI
import SwiftData

// صفحة: اختصار جديد
// ما تعتمد على أي موديل: عند الحفظ ينادي onSave(الإيموجي، النص).
struct AddShortcutView: View {
    let savedShortcuts: [StoredShortcut]
    let onSave: (_ emoji: String, _ text: String) -> Void

    init(
        savedShortcuts: [StoredShortcut] = [
            .init(emoji: "👋", text: "السلام عليكم ممكن المنيو؟"),
            .init(emoji: "☕", text: "ابي قهوة اليوم"),
            .init(emoji: "🙏", text: "شكراً لك!"),
            .init(emoji: "❓", text: "ممكن تعيد كلامك؟"),
            .init(emoji: "🚻", text: "وين دورة المياه؟", isEnabled: false)
        ],
        onSave: @escaping (_ emoji: String, _ text: String) -> Void = { _, _ in }
    ) {
        self.savedShortcuts = savedShortcuts
        self.onSave = onSave

        let initialEmoji = "☕"
        let savedEmojis = savedShortcuts.map(\.emoji)
        let initialEmojis = ([("☕"), "🍽️", "💧", "🚻", "🙏", "❓", "👍", "🏠"] + savedEmojis)
            .reduce(into: [String]()) { result, item in
                if !result.contains(item) {
                    result.append(item)
                }
            }

        _emoji = State(initialValue: initialEmoji)
        _text = State(initialValue: savedShortcuts.first(where: { $0.emoji == initialEmoji })?.text ?? "")
        _emojis = State(initialValue: initialEmojis)
    }

    @Environment(\.dismiss) private var dismiss
    @State private var emoji = "☕"
    @State private var text = ""
    @State private var showAddEmoji = false

    @State private var emojis = ["☕", "🍽️", "💧", "🚻", "🙏", "❓", "👍", "🏠"]
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 4)
    private var trimmed: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

    // الألوان (يفضّل نقلها إلى Assets مع نسخة داكنة وIncrease Contrast)
    fileprivate enum Palette {
        static func hex(_ v: UInt32) -> Color {
            Color(.sRGB, red: Double((v >> 16) & 0xFF) / 255,
                  green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255)
        }
        static let blue = hex(0x2F6FB5)
        static let gray = hex(0xE5E5EA)
        static let background = hex(0xFAF9F6)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(emoji)
                        .font(.system(size: 56))
                        .frame(width: 96, height: 96)
                        .background(Palette.blue.opacity(0.12),
                                    in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                        .frame(maxWidth: .infinity)
                        .accessibilityLabel("الإيموجي المختار \(emoji)")

                    sectionLabel("اختر الإيموجي (عنوان الاختصار فقط)")
                    LazyVGrid(columns: columns, spacing: 8) {
                        ForEach(emojis, id: \.self) { e in
                            Button { selectEmoji(e) } label: {
                                Text(e)
                                    .font(.system(size: 28))
                                    .frame(maxWidth: .infinity, minHeight: 52)
                                    .background(.white, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .strokeBorder(Palette.blue, lineWidth: emoji == e ? 2 : 0)
                                    )
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(emoji == e ? .isSelected : [])
                        }

                        Button {
                            showAddEmoji = true
                        } label: {
                            Image(systemName: "plus")
                                .font(.title2.weight(.semibold))
                                .foregroundStyle(Palette.blue)
                                .frame(maxWidth: .infinity, minHeight: 52)
                                .background(.white, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .strokeBorder(Palette.blue.opacity(0.35), lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("إضافة إيموجي")
                        .accessibilityHint("إضافة إيموجي جديد إلى القائمة")
                    }

                    sectionLabel("النص")
                    TextField("اكتب نص الاختصار", text: $text)
                        .padding(16)
                        .background(.white, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                    sectionLabel("النص اللي يظهر في المحادثة عند الإرسال")
                    Text(trimmed.isEmpty ? "سيظهر النص هنا بعد كتابته" : trimmed)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .background(Palette.gray, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(18)
            }
            .background(Palette.background)
            .navigationTitle("اختصار جديد")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("إلغاء") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("حفظ") {
                        onSave(emoji, trimmed)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(trimmed.isEmpty)
                }
            }
        }
        .tint(Palette.blue)
        .sheet(isPresented: $showAddEmoji) {
            AddEmojiView { newEmoji in
                let trimmedEmoji = newEmoji.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmedEmoji.isEmpty, !emojis.contains(trimmedEmoji) else { return }
                emojis.append(trimmedEmoji)
                emoji = trimmedEmoji
                text = ""
            }
        }
        .onAppear {
            for savedEmoji in savedShortcuts.map(\.emoji) where !emojis.contains(savedEmoji) {
                emojis.append(savedEmoji)
            }
            selectEmoji(emoji)
        }
    }

    private func selectEmoji(_ selectedEmoji: String) {
        emoji = selectedEmoji
        text = savedShortcuts.first(where: { $0.emoji == selectedEmoji })?.text ?? ""
    }

    private struct AddEmojiView: View {
        @Environment(\.dismiss) private var dismiss
        @State private var newEmoji = ""
        let onAdd: (String) -> Void

        var body: some View {
            NavigationStack {
                VStack(spacing: 18) {
                    Text("أضف إيموجي جديد")
                        .font(.headline)

                    TextField("اكتب الإيموجي هنا", text: $newEmoji)
                        .font(.system(size: 42))
                        .multilineTextAlignment(.center)
                        .frame(height: 72)
                        .background(.white, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.black.opacity(0.1)))

                    Text("يمكنك كتابة أي إيموجي من لوحة المفاتيح")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Palette.background)
                .navigationTitle("إضافة إيموجي")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("إلغاء") { dismiss() }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("إضافة") {
                            onAdd(newEmoji)
                            dismiss()
                        }
                        .disabled(newEmoji.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
            }
            .tint(Palette.blue)
        }
    }

    private func sectionLabel(_ title: String) -> some View {
        Text(title)
            .font(.footnote)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 6)
    }
}

#Preview {
    AddShortcutView()
        .environment(\.layoutDirection, .rightToLeft)
        .environment(\.locale, Locale(identifier: "ar"))
}