import SwiftUI
import UIKit

struct SettingsAddShortcutView: View {
    @Bindable var vm: SettingsViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("اختاري الإيموجي")
                        .font(.footnote)
                        .foregroundStyle(.secondary)

                    ZStack {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color(.secondarySystemBackground))
                        if vm.newEmoji.isEmpty {
                            Text("🙂").font(.system(size: 60)).opacity(0.25)
                        }
                        EmojiTextField(text: $vm.newEmoji)
                    }
                    .frame(width: 110, height: 110)
                    .frame(maxWidth: .infinity)

                    Text("النص")
                        .font(.footnote)
                        .foregroundStyle(.secondary)

                    TextField("اكتبي الجملة", text: $vm.newText)
                        .padding()
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .padding()
            }
            .navigationTitle("اختصار جديد")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("إلغاء") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("حفظ") {
                        vm.saveNewShortcut()
                        dismiss()
                    }
                    .disabled(!vm.canSave)
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

// MARK: - حقل يفتح كيبورد الإيموجي

final class UIEmojiTextField: UITextField {
    override var textInputContextIdentifier: String? { "" }

    override var textInputMode: UITextInputMode? {
        UITextInputMode.activeInputModes.first { $0.primaryLanguage == "emoji" }
            ?? super.textInputMode
    }
}

extension Character {
    var isEmoji: Bool {
        guard let first = unicodeScalars.first else { return false }
        return first.properties.isEmojiPresentation
            || (first.properties.isEmoji && unicodeScalars.count > 1)
    }
}

struct EmojiTextField: UIViewRepresentable {
    @Binding var text: String

    func makeUIView(context: Context) -> UIEmojiTextField {
        let tf = UIEmojiTextField()
        tf.textAlignment = .center
        tf.font = .systemFont(ofSize: 60)
        tf.tintColor = .clear
        tf.delegate = context.coordinator
        tf.addTarget(context.coordinator,
                     action: #selector(Coordinator.changed(_:)),
                     for: .editingChanged)
        return tf
    }

    func updateUIView(_ uiView: UIEmojiTextField, context: Context) {
        if uiView.text != text { uiView.text = text }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UITextFieldDelegate {
        var parent: EmojiTextField
        init(_ parent: EmojiTextField) { self.parent = parent }

        @objc func changed(_ tf: UITextField) {
            if let last = tf.text?.last, last.isEmoji {
                parent.text = String(last)
            }
            tf.text = parent.text
        }
    }
}
