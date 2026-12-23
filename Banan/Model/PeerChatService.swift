import Foundation
import MultipeerConnectivity
import UIKit

struct PeerWireMessage: Codable {
    let id: UUID
    let text: String
    let sender: String
}

final class PeerChatService: NSObject {
    private let roomID: String
    private let peerID = MCPeerID(displayName: UIDevice.current.name)
    private let session: MCSession
    private let advertiser: MCNearbyServiceAdvertiser
    private let browser: MCNearbyServiceBrowser

    var onMessage: ((PeerWireMessage) -> Void)?
    var onConnectionChanged: ((Bool) -> Void)?

    init(roomID: String) {
        self.roomID = roomID
        self.session = MCSession(
            peer: peerID,
            securityIdentity: nil,
            encryptionPreference: .required
        )
        self.advertiser = MCNearbyServiceAdvertiser(
            peer: peerID,
            discoveryInfo: ["room": roomID],
            serviceType: "banan-chat"
        )
        self.browser = MCNearbyServiceBrowser(
            peer: peerID,
            serviceType: "banan-chat"
        )
        super.init()

        session.delegate = self
        advertiser.delegate = self
        browser.delegate = self
    }

    func start() {
        advertiser.startAdvertisingPeer()
        browser.startBrowsingForPeers()
    }

    func stop() {
        advertiser.stopAdvertisingPeer()
        browser.stopBrowsingForPeers()
        session.disconnect()
    }

    func send(_ message: PeerWireMessage) {
        guard !session.connectedPeers.isEmpty,
              let data = try? JSONEncoder().encode(message)
        else { return }

        try? session.send(data, toPeers: session.connectedPeers, with: .reliable)
    }
}

extension PeerChatService: MCNearbyServiceAdvertiserDelegate {
    func advertiser(
        _ advertiser: MCNearbyServiceAdvertiser,
        didReceiveInvitationFromPeer peerID: MCPeerID,
        withContext context: Data?,
        invitationHandler: @escaping (Bool, MCSession?) -> Void
    ) {
        invitationHandler(true, session)
    }

    func advertiser(
        _ advertiser: MCNearbyServiceAdvertiser,
        didNotStartAdvertisingPeer error: Error
    ) {
        onConnectionChanged?(false)
    }
}

extension PeerChatService: MCNearbyServiceBrowserDelegate {
    func browser(
        _ browser: MCNearbyServiceBrowser,
        foundPeer peerID: MCPeerID,
        withDiscoveryInfo info: [String: String]?
    ) {
        guard info?["room"] == roomID else { return }
        browser.invitePeer(peerID, to: session, withContext: roomID.data(using: .utf8), timeout: 30)
    }

    func browser(_ browser: MCNearbyServiceBrowser, lostPeer peerID: MCPeerID) {}
}

extension PeerChatService: MCSessionDelegate {
    func session(
        _ session: MCSession,
        peer peerID: MCPeerID,
        didChange state: MCSessionState
    ) {
        onConnectionChanged?(state == .connected)
    }

    func session(
        _ session: MCSession,
        didReceive data: Data,
        fromPeer peerID: MCPeerID
    ) {
        guard let message = try? JSONDecoder().decode(PeerWireMessage.self, from: data) else {
            return
        }
        onMessage?(message)
    }

    func session(
        _ session: MCSession,
        didReceive stream: InputStream,
        withName streamName: String,
        fromPeer peerID: MCPeerID
    ) {}

    func session(
        _ session: MCSession,
        didStartReceivingResourceWithName resourceName: String,
        fromPeer peerID: MCPeerID,
        with progress: Progress
    ) {}

    func session(
        _ session: MCSession,
        didFinishReceivingResourceWithName resourceName: String,
        fromPeer peerID: MCPeerID,
        at localURL: URL?,
        withError error: Error?
    ) {}
}
