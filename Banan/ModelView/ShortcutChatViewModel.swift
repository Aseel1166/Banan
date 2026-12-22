//
//  ShortcutChatViewModel.swift
//  Banan
//
//  Created by Dhay Bandar  on 21/12/2026.
//
import Foundation
import Combine
 
final class ShortcutChatViewModel: ObservableObject {
    private let shortcutsStorageKey = "banan.shortcuts"

    private static let defaultShortcuts: [Shortcut] = [
        .init(emoji: "👋", text: "السلام عليكم ممكن المنيو؟"),
        .init(emoji: "☕", text: "ابي قهوة اليوم"),
        .init(emoji: "🙏", text: "شكراً لك!"),
        .init(emoji: "❓", text: "ممكن تعيد كلامك؟"),
        .init(emoji: "🚻", text: "وين دورة المياه؟", isEnabled: false)
    ]

    @Published private(set) var shortcuts: [Shortcut]

    init() {
        var loadedShortcuts = Self.defaultShortcuts

        if let data = UserDefaults.standard.data(forKey: shortcutsStorageKey),
           let savedShortcuts = try? JSONDecoder().decode([Shortcut].self, from: data) {
            for savedShortcut in savedShortcuts {
                if let index = loadedShortcuts.firstIndex(where: { $0.emoji == savedShortcut.emoji }) {
                    loadedShortcuts[index].text = savedShortcut.text
                    loadedShortcuts[index].isEnabled = savedShortcut.isEnabled
                } else {
                    loadedShortcuts.append(savedShortcut)
                }
            }
        }

        shortcuts = loadedShortcuts
        saveShortcuts()
    }
    @Published private(set) var messages: [ChatMessage] = [
        .init(text: "السلام عليكم ممكن المنيو؟", sender: .first),
        .init(text: "وعليكم السلام، أكيد تفضل", sender: .second)
    ]
 
    var enabledShortcuts: [Shortcut] { shortcuts.filter(\.isEnabled) }
 
    func sendShortcut(_ shortcut: Shortcut) {
        send(shortcut.text)
    }

    // يرسل النص (ونص الاختصار، مو الإيموجي)
    func send(_ text: String) {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        messages.append(.init(text: t, sender: .first))
    }
 
    func addShortcut(emoji: String, text: String) {
        if let index = shortcuts.firstIndex(where: { $0.emoji == emoji }) {
            shortcuts[index].text = text
        } else {
            shortcuts.append(.init(emoji: emoji, text: text))
        }
        saveShortcuts()
    }

    private func saveShortcuts() {
        guard let data = try? JSONEncoder().encode(shortcuts) else { return }
        UserDefaults.standard.set(data, forKey: shortcutsStorageKey)
    }
}
