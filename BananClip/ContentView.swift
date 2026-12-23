import SwiftUI

struct ContentView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var roomID: UUID?
    @State private var service: ClipChatService?
    @State private var messages: [ClipMessage] = []
    @State private var draft = ""
    @State private var showEndConfirmation = false
    @State private var showEndedNotice = false

    var body: some View {
        NavigationStack {
            Group {
                if roomID == nil {
                    ContentUnavailableView(
                        "افتح المحادثة من QR",
                        systemImage: "qrcode",
                        description: Text("هذا الـ App Clip يحتاج رابط المحادثة.")
                    )
                } else {
                    chatContent
                }
            }
            .navigationTitle("محادثة Banan")
            .toolbar {
                if roomID != nil {
                    Button("إنهاء") {
                        showEndConfirmation = true
                    }
                }
            }
            .alert("إنهاء المحادثة", isPresented: $showEndConfirmation) {
                Button("إلغاء", role: .cancel) {}
                Button("تأكيد", role: .destructive) {
                    service?.end()
                    dismiss()
                }
            } message: {
                Text("هل أنت متأكد أنك تريد إنهاء المحادثة؟")
            }
            .alert("انتهت المحادثة", isPresented: $showEndedNotice) {
                Button("حسنًا") {
                    dismiss()
                }
            } message: {
                Text("الطرف الآخر خرج من المحادثة.")
            }
        }
        .onOpenURL { url in
            openRoom(from: url)
        }
    }

    private var chatContent: some View {
        VStack(spacing: 0) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 10) {
                    ForEach(messages) { message in
                        Text(message.text)
                            .padding(12)
                            .background(Color.blue.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding()
            }

            HStack {
                TextField("اكتب رسالتك", text: $draft, axis: .vertical)
                    .textFieldStyle(.roundedBorder)

                Button("إرسال") {
                    let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !text.isEmpty else { return }
                    service?.send(text)
                    draft = ""
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
        }
    }

    private func openRoom(from url: URL) {
        guard let room = URLComponents(url: url, resolvingAgainstBaseURL: false)?
            .queryItems?
            .first(where: { $0.name == "room" })?
            .value,
            let id = UUID(uuidString: room)
        else { return }

        roomID = id
        let newService = ClipChatService(roomID: id)
        service = newService
        newService.onMessages = { newMessages in
            messages.append(contentsOf: newMessages.filter { message in
                !messages.contains(where: { $0.id == message.id })
            })
        }
        newService.onEnded = {
            showEndedNotice = true
        }
        newService.start()
    }
}

#Preview {
    ContentView()
}
