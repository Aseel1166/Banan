//
//  ShortcutChatView.swift
//  Banan
//
//  Created by Dhay Bandar  on 21/12/2026.
//
import SwiftUI
import SwiftData
import SwiftData

// صفحة: المحادثة (دور الأصم) + لوحة الاختصارات
// البيانات والمنطق في ShortcutChatViewModel (فولدر ModelView).
struct ShortcutChatView: View {
    fileprivate enum Role: String, CaseIterable, Identifiable {
        case deaf = "الأصم", hearing = "السامع"
        var id: Self { self }
    }
    fileprivate enum Palette {
        static func hex(_ v: UInt32) -> Color {
            Color(.sRGB, red: Double((v >> 16) & 0xFF) / 255,
                  green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255)
        }
        static let blue = hex(0x2F6FB5)
        static let gray = hex(0xE5E5EA)
        static let background = hex(0xFAF9F6)
        static let panel = hex(0xEDEEF1)
    }

    @Environment(\.modelContext) private var modelContext
    @StateObject private var vm = ShortcutChatViewModel()
    @State private var role: Role = .deaf
    @State private var draft = ""
    @State private var showShortcuts = true
    @State private var showAddShortcut = false

    var body: some View {
        VStack(spacing: 0) {
            header
            Picker("الدور", selection: $role) {
                ForEach(Role.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)

            messageList
            inputBar

            if showShortcuts {
                ShortcutsPanel(shortcuts: vm.enabledShortcuts,
                               onSend: vm.sendShortcut,
                               onAdd: { showAddShortcut = true })
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            } else {
                SignKeyboardPlaceholder()   // بدّليه بكيبورد حروف الإشارة الحقيقي
            }
        }
        .background(Palette.background)
        .onAppear {
            vm.configure(context: modelContext)
        }
        .onAppear {
            vm.configure(context: modelContext)
        }
        .tint(Palette.blue)
        .sheet(isPresented: $showAddShortcut) {
            AddShortcutView(savedShortcuts: vm.shortcuts) { emoji, text in
                vm.addShortcut(emoji: emoji, text: text)
            }
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: "person.fill")
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(Palette.blue, in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("محادثة على جوال واحد").font(.headline)
                Text(role == .deaf ? "دور الأصم يكتب" : "دور السامع يكتب")
                    .font(.caption)
                    .foregroundStyle(Palette.blue)
            }
            Spacer()
            Button { /* خروج من المحادثة */ } label: {
                Image(systemName: "rectangle.portrait.and.arrow.right")
                    .foregroundStyle(.red)
                    .frame(width: 44, height: 44)
                    .background(Color.red.opacity(0.12), in: Circle())
            }
            .accessibilityLabel("خروج")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.white)
    }

    // الرمادي (الأول) بالـ leading، والأزرق (الثاني) بالـ trailing
    private var messageList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 10) {
                    ForEach(vm.messages) { m in
                        Text(m.text)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .foregroundStyle(m.sender == .second ? Color.white : Color.primary)
                            .background(m.sender == .second ? Palette.blue : Palette.gray,
                                        in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                            .frame(maxWidth: .infinity,
                                   alignment: m.sender == .first ? .leading : .trailing)
                            .id(m.id)
                    }
                }
                .padding(16)
            }
            .onChange(of: vm.messages.count) {
                if let last = vm.messages.last {
                    withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                }
            }
        }
    }

    private var inputBar: some View {
        HStack(spacing: 8) {
            Button {
                withAnimation(.snappy) { showShortcuts.toggle() }
            } label: {
                Image(systemName: showShortcuts ? "chevron.down" : "chevron.up")
                    .font(.headline)
                    .foregroundStyle(showShortcuts ? Color.white : Palette.blue)
                    .frame(width: 44, height: 44)
                    .background(showShortcuts ? Palette.blue : Palette.gray, in: Circle())
            }
            .accessibilityLabel("الاختصارات")

            HStack {
                TextField("اكتب رسالة", text: $draft)
                Button {
                    vm.send(draft)
                    draft = ""
                } label: {
                    Image(systemName: "arrow.up.circle.fill").font(.title)
                }
                .disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty)
                .accessibilityLabel("إرسال")
            }
            .padding(.leading, 16)
            .padding(.trailing, 4)
            .frame(minHeight: 44)
            .background(.white, in: Capsule())
            .overlay(Capsule().strokeBorder(Color.black.opacity(0.1)))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    // MARK: Subviews
    fileprivate struct ShortcutsPanel: View {
        let shortcuts: [StoredShortcut]
        let onSend: (StoredShortcut) -> Void
        let onAdd: () -> Void
        private let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 2)

        var body: some View {
            VStack(spacing: 10) {
                HStack {
                    Text("اختصاراتي").font(.footnote.bold())
                    Spacer()
                    Button(action: onAdd) {
                        Label("إضافة", systemImage: "plus").font(.footnote.bold())
                    }
                }
                .padding(.horizontal, 4)

                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(shortcuts) { s in
                        Button { onSend(s) } label: {
                            Text(s.emoji)
                                .font(.system(size: 52))
                                .frame(maxWidth: .infinity, minHeight: 108)
                                .background(.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(s.text)   // VoiceOver يقرأ النص مو الإيموجي
                        .accessibilityHint("يرسل الاختصار")
                    }
                }

                Text("اضغط على الاختصار لإرساله")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 12)
            .padding(.top, 12)
            .padding(.bottom, 8)
            .frame(maxWidth: .infinity)
            .background(Palette.panel)
        }
    }

    fileprivate struct SignKeyboardPlaceholder: View {
        var body: some View {
            Palette.panel
                .frame(height: 300)
                .overlay(Text("كيبورد حروف الإشارة").foregroundStyle(.secondary))
        }
    }
}

#Preview {
    ShortcutChatView()
        .modelContainer(for: [StoredShortcut.self, UserSettings.self], inMemory: true)
        .modelContainer(for: [StoredShortcut.self, UserSettings.self], inMemory: true)
        .environment(\.layoutDirection, .rightToLeft)
        .environment(\.locale, Locale(identifier: "ar"))
}
