//
//  Shortcut.swift
//  Banan
//
//  Created by Dhay Bandar  on 21/12/2026.
import Foundation

struct Shortcut: Identifiable, Hashable, Codable {
    let id = UUID()
    var emoji: String        // عنوان الاختصار
    var text: String         // النص اللي يطلع في المحادثة
    var isEnabled = true
}
