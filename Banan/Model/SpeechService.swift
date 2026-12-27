import AVFoundation

/// Speaks text aloud, like Apple's Live Speech, so the hearing person can listen instead of reading.
/// Uses the on-device speech synthesizer, so it works without internet.
@MainActor
final class SpeechService: NSObject {
    static let shared = SpeechService()

    /// The rate range that sounds natural; AVSpeechUtterance itself accepts 0...1.
    nonisolated static let rateRange: ClosedRange<Double> = 0.3...0.6
    nonisolated static let defaultRate = Double(AVSpeechUtteranceDefaultSpeechRate)

    private let synthesizer = AVSpeechSynthesizer()

    /// Changing the audio session can block, so it happens here instead of on the main thread.
    /// The queue is serial, so activate and release requests keep their order.
    private let audioSessionQueue = DispatchQueue(label: "banan.speech.audio-session")

    private override init() {
        super.init()
        synthesizer.delegate = self
    }

    /// - Parameter interrupting: `true` replaces whatever is being spoken (the speak buttons),
    ///   `false` waits for it to finish (messages sent one after another).
    func speak(_ text: String, rate: Double = SpeechService.defaultRate, interrupting: Bool = true) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let clampedRate = Float(min(max(rate, Self.rateRange.lowerBound), Self.rateRange.upperBound))

        // Play even when the silent switch is on, and lower other audio while speaking.
        audioSessionQueue.async {
            let session = AVAudioSession.sharedInstance()
            try? session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
            try? session.setActive(true)

            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    SpeechService.shared.enqueue(trimmed, rate: clampedRate, interrupting: interrupting)
                }
            }
        }
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
    }

    private func enqueue(_ text: String, rate: Float, interrupting: Bool) {
        if interrupting {
            synthesizer.stopSpeaking(at: .immediate)
        }

        let utterance = AVSpeechUtterance(string: text)
        // Falls back to the system voice when no Arabic voice is installed.
        utterance.voice = AVSpeechSynthesisVoice(language: "ar-SA")
        utterance.rate = rate
        synthesizer.speak(utterance)
    }

    /// Lets other audio return to normal volume once nothing is left to speak.
    private func releaseAudioIfIdle() {
        guard !synthesizer.isSpeaking else { return }
        audioSessionQueue.async {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
    }
}

extension SpeechService: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in self.releaseAudioIfIdle() }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in self.releaseAudioIfIdle() }
    }
}
