import SwiftUI

struct QRCodeSheet: View {
    let roomID: String
    var onStart: () -> Void = {}

    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel: QRCodeViewModel

    init(roomID: String, onStart: @escaping () -> Void = {}) {
        self.roomID = roomID
        self.onStart = onStart
        _viewModel = StateObject(
            wrappedValue: QRCodeViewModel(room: ChatRoom(id: roomID))
        )
    }

    private let blue = Color(red: 0.29, green: 0.43, blue: 0.68)
    private let background = Color(red: 0.98, green: 0.976, blue: 0.965)

    var body: some View {
        VStack(spacing: 16) {
            Text("امسح الكود لبدء المحادثة")
                .font(.title2.bold())
                .foregroundStyle(blue)

            Text("اجعل الطرف الآخر يمسح هذا الرمز بالكاميرا")
                .foregroundStyle(.secondary)

            if let image = viewModel.qrImage {
                Image(uiImage: image)
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 220, height: 220)
                    .padding(16)
                    .background(.white, in: RoundedRectangle(cornerRadius: 16))
                    .accessibilityLabel("رمز QR لبدء المحادثة")
            }

         
            Button {
                dismiss()
                onStart()
            } label: {
                Text("بدء المحادثة")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(blue, in: Capsule())
            }
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 24)
        .padding(.top, 32)
        .padding(.bottom, 8)
        .onAppear { viewModel.generateQRCode() }
        .presentationDetents([.height(560)])
        .presentationCornerRadius(40)
        .presentationBackground(background)
        .preferredColorScheme(.light)
    }
}

#Preview {
    Color.gray
        .sheet(isPresented: .constant(true)) {
            QRCodeSheet(roomID: UUID().uuidString)
        }
}
