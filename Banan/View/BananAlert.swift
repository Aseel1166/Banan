import SwiftUI

/// A button shown in a `bananAlert`.
struct BananAlertButton: Identifiable {
    enum Role { case normal, cancel, destructive }

    let id = UUID()
    let title: String
    var role: Role = .normal
    var action: () -> Void = {}
}

extension View {
    /// An alert that looks like the system one but is laid out right-to-left.
    /// System alerts ignore SwiftUI's layout direction, so Arabic text would start from the left.
    /// Buttons are listed in reading order, so the first one sits on the right.
    func bananAlert(
        _ title: String,
        message: String,
        isPresented: Binding<Bool>,
        buttons: [BananAlertButton]
    ) -> some View {
        overlay {
            if isPresented.wrappedValue {
                BananAlertCard(title: title, message: message, buttons: buttons) {
                    isPresented.wrappedValue = false
                }
                .transition(.opacity)
            }
        }
        .animation(.snappy, value: isPresented.wrappedValue)
    }
}

private struct BananAlertCard: View {
    let title: String
    let message: String
    let buttons: [BananAlertButton]
    let dismiss: () -> Void

    var body: some View {
        ZStack {
            // Dims the screen and keeps taps from reaching the content behind the alert.
            Color.black.opacity(0.3)
                .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.headline)
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                HStack(spacing: 10) {
                    ForEach(buttons) { button in
                        Button {
                            dismiss()
                            button.action()
                        } label: {
                            Text(button.title)
                                .font(.body.weight(button.role == .normal ? .regular : .medium))
                                .foregroundStyle(button.role == .destructive ? Color.red : Color.primary)
                                .frame(maxWidth: .infinity, minHeight: 48)
                                .background(Color.gray.opacity(0.18), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.top, 14)
            }
            .padding(20)
            .frame(width: 300)
            .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 34))
        }
        .environment(\.layoutDirection, .rightToLeft)
        .accessibilityAddTraits(.isModal)
    }
}

#Preview {
    Color.white.bananAlert(
        "إنهاء المحادثة",
        message: "هل أنت متأكد أنك تريد إنهاء المحادثة؟",
        isPresented: .constant(true),
        buttons: [
            BananAlertButton(title: "إلغاء", role: .cancel),
            BananAlertButton(title: "تأكيد", role: .destructive)
        ]
    )
}
