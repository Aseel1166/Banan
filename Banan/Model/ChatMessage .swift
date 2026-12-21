//
//  ChatMessage 2.swift
//  Banan
//
//  Created by Dhay Bandar  on 21/12/2026.
//

import Foundation

struct ChatMessage: Identifiable {
    enum Sender { case first, second }   // first = رمادي، second = أزرق
    let id = UUID()
    let text: String
    let sender: Sender
}
