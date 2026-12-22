import UIKit
import Combine
import CoreImage.CIFilterBuiltins

final class QRCodeViewModel: ObservableObject {
    @Published private(set) var qrImage: UIImage?

    private let room: ChatRoom

    init(room: ChatRoom = ChatRoom()) {
        self.room = room
    }

    var roomID: String { room.id }

    func generateQRCode() {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(room.clipURL.utf8)
        filter.correctionLevel = "M"

        guard let output = filter.outputImage,
              let cgImage = CIContext().createCGImage(output, from: output.extent)
        else { return }

        qrImage = UIImage(cgImage: cgImage)
    }
}
