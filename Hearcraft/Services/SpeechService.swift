import AVFoundation
import Combine
import Foundation

@MainActor
final class SpeechService: NSObject, ObservableObject {
    let objectWillChange = ObservableObjectPublisher()
    private let synthesizer = AVSpeechSynthesizer()

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func speak(_ text: String, speechSpeed: Double = 1.0) {
        guard !text.isEmpty else { return }
        let utterance = AVSpeechUtterance(string: text)
        let baseRate = AVSpeechUtteranceDefaultSpeechRate
        let scaled = baseRate * Float(speechSpeed)
        utterance.rate = min(max(scaled, AVSpeechUtteranceMinimumSpeechRate), AVSpeechUtteranceMaximumSpeechRate)
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        synthesizer.speak(utterance)
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
    }
}

extension SpeechService: AVSpeechSynthesizerDelegate {}
