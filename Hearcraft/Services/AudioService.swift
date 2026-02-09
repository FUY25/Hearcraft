//
//  AudioService.swift
//  Hearcraft
//
//  Audio capture and playback service using AVFoundation
//

import Foundation
import AVFoundation
import Combine

/// Service for handling microphone capture and audio playback
@MainActor
final class AudioService: NSObject, ObservableObject {

    // MARK: - Published Properties

    @Published var isCapturing: Bool = false
    @Published var hasPermission: Bool = false
    @Published var audioLevel: Float = 0.0

    // MARK: - Callbacks

    /// Called when audio data is captured from the microphone
    var onAudioCaptured: ((Data) -> Void)?

    /// Called when an error occurs
    var onError: ((Error) -> Void)?

    // MARK: - Private Properties

    private var audioEngine: AVAudioEngine?
    private var inputNode: AVAudioInputNode?
    private var audioPlayer: AVAudioPlayerNode?
    private var timePitch: AVAudioUnitTimePitch?
    private var audioFormat: AVAudioFormat?

    // Input format: 16-bit PCM, 16kHz, mono
    private let inputSampleRate: Double = 16000
    private let inputChannels: AVAudioChannelCount = 1

    // Output format: 24kHz for Gemini audio responses
    private let outputSampleRate: Double = 24000

    private var audioBuffer: Data = Data()
    private let bufferSize: AVAudioFrameCount = 512

    // Smoothing only (no app-level gate)
    private var smoothedLevel: Float = 0.0
    private let smoothingFactor: Float = 0.2

    private var playbackRate: Float = 1.0

    // MARK: - Initialization

    override init() {
        super.init()
        setupAudioSession()
    }

    // MARK: - Public Methods

    /// Request microphone permission
    func requestPermission() async -> Bool {
        let status = AVAudioApplication.shared.recordPermission

        switch status {
        case .granted:
            hasPermission = true
            return true
        case .denied:
            hasPermission = false
            return false
        case .undetermined:
            let granted = await AVAudioApplication.requestRecordPermission()
            hasPermission = granted
            return granted
        @unknown default:
            hasPermission = false
            return false
        }
    }

    /// Start capturing audio from the microphone
    func startCapturing() throws {
        guard hasPermission else {
            throw AudioError.permissionDenied
        }

        guard !isCapturing else { return }

        setupAudioEngine()

        do {
            try audioEngine?.start()
            isCapturing = true
        } catch {
            throw AudioError.engineStartFailed(error)
        }
    }

    /// Stop capturing audio
    func stopCapturing() {
        audioEngine?.stop()
        inputNode?.removeTap(onBus: 0)
        isCapturing = false
        audioLevel = 0.0
    }

    /// Play audio data received from Gemini API
    /// - Parameter data: PCM audio data at 24kHz
    func playAudio(data: Data) {
        Task.detached { [weak self] in
            await self?.playAudioData(data)
        }
    }

    /// Stop any currently playing audio
    func stopPlayback() {
        audioPlayer?.stop()
    }

    /// Update playback rate for model audio output
    func setPlaybackRate(_ rate: Double) {
        let clamped = max(0.5, min(rate, 5.0))
        playbackRate = Float(clamped)
        timePitch?.rate = playbackRate
    }

    // MARK: - Private Methods

    private func setupAudioSession() {
        let session = AVAudioSession.sharedInstance()

        do {
            try session.setCategory(.playAndRecord, mode: .voiceChat, options: [.defaultToSpeaker, .allowBluetooth])
            try session.setActive(true)
            if session.isInputGainSettable {
                try session.setInputGain(1.0)
            }
        } catch {
            print("Failed to setup audio session: \(error)")
        }
    }

    private func setupAudioEngine() {
        audioEngine = AVAudioEngine()

        guard let engine = audioEngine else { return }

        inputNode = engine.inputNode

        guard let inputNode = inputNode else { return }

        // Get the native format
        let nativeFormat = inputNode.outputFormat(forBus: 0)

        // Create target format for 16kHz mono
        guard let targetFormat = AVAudioFormat(
            commonFormat: .pcmFormatInt16,
            sampleRate: inputSampleRate,
            channels: inputChannels,
            interleaved: true
        ) else {
            onError?(AudioError.formatCreationFailed)
            return
        }

        audioFormat = targetFormat

        // Install tap on input node
        inputNode.installTap(onBus: 0, bufferSize: bufferSize, format: nativeFormat) { [weak self] buffer, time in
            self?.processAudioBuffer(buffer, from: nativeFormat, to: targetFormat)
        }

        // Setup player for output
        setupAudioPlayer()
    }

    private func processAudioBuffer(_ buffer: AVAudioPCMBuffer, from sourceFormat: AVAudioFormat, to targetFormat: AVAudioFormat) {
        // Calculate audio level
        if let channelData = buffer.floatChannelData?[0] {
            let frameLength = Int(buffer.frameLength)
            var sum: Float = 0
            for i in 0..<frameLength {
                sum += abs(channelData[i])
            }
            let average = sum / Float(frameLength)

            smoothedLevel = (smoothedLevel * (1 - smoothingFactor)) + (average * smoothingFactor)

            Task { @MainActor [weak self] in
                self?.audioLevel = smoothedLevel
            }

        }

        // Convert to target format
        guard let converter = AVAudioConverter(from: sourceFormat, to: targetFormat) else {
            return
        }

        let ratio = targetFormat.sampleRate / sourceFormat.sampleRate
        let outputFrameCapacity = AVAudioFrameCount(Double(buffer.frameLength) * ratio)

        guard let outputBuffer = AVAudioPCMBuffer(
            pcmFormat: targetFormat,
            frameCapacity: outputFrameCapacity
        ) else {
            return
        }

        var error: NSError?
        let inputBlock: AVAudioConverterInputBlock = { _, outStatus in
            outStatus.pointee = .haveData
            return buffer
        }

        converter.convert(to: outputBuffer, error: &error, withInputFrom: inputBlock)

        if let error = error {
            print("Conversion error: \(error)")
            return
        }

        // Convert buffer to Data
        guard let int16Data = outputBuffer.int16ChannelData else { return }

        let data = Data(bytes: int16Data[0], count: Int(outputBuffer.frameLength) * MemoryLayout<Int16>.size)

        Task { @MainActor [weak self] in
            self?.onAudioCaptured?(data)
        }
    }

    private func setupAudioPlayer() {
        guard let engine = audioEngine else { return }

        audioPlayer = AVAudioPlayerNode()
        timePitch = AVAudioUnitTimePitch()

        guard let player = audioPlayer, let timePitch = timePitch else { return }

        engine.attach(player)
        engine.attach(timePitch)

        // Create output format for 24kHz playback
        guard let outputFormat = AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: outputSampleRate,
            channels: 1,
            interleaved: false
        ) else { return }

        timePitch.rate = playbackRate
        engine.connect(player, to: timePitch, format: outputFormat)
        engine.connect(timePitch, to: engine.mainMixerNode, format: outputFormat)
    }

    private func playAudioData(_ data: Data) async {
        guard let engine = audioEngine, let player = audioPlayer else { return }

        // Create format for 24kHz 16-bit PCM
        guard let inputFormat = AVAudioFormat(
            commonFormat: .pcmFormatInt16,
            sampleRate: outputSampleRate,
            channels: 1,
            interleaved: true
        ) else { return }

        // Create output format
        guard let outputFormat = AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: outputSampleRate,
            channels: 1,
            interleaved: false
        ) else { return }

        // Create buffer from data
        let frameCount = AVAudioFrameCount(data.count / MemoryLayout<Int16>.size)

        guard let inputBuffer = AVAudioPCMBuffer(pcmFormat: inputFormat, frameCapacity: frameCount) else {
            return
        }

        inputBuffer.frameLength = frameCount

        // Copy data to buffer
        data.withUnsafeBytes { rawBufferPointer in
            if let baseAddress = rawBufferPointer.baseAddress {
                memcpy(inputBuffer.int16ChannelData![0], baseAddress, data.count)
            }
        }

        // Convert to float format for playback
        guard let converter = AVAudioConverter(from: inputFormat, to: outputFormat) else {
            return
        }

        guard let outputBuffer = AVAudioPCMBuffer(pcmFormat: outputFormat, frameCapacity: frameCount) else {
            return
        }

        var error: NSError?
        let inputBlock: AVAudioConverterInputBlock = { _, outStatus in
            outStatus.pointee = .haveData
            return inputBuffer
        }

        converter.convert(to: outputBuffer, error: &error, withInputFrom: inputBlock)

        if error != nil { return }

        // Play the buffer
        if !engine.isRunning {
            do {
                try engine.start()
            } catch {
                return
            }
        }

        if !player.isPlaying {
            player.play()
        }

        player.scheduleBuffer(outputBuffer, completionHandler: nil)
    }

}

// MARK: - Error Types

enum AudioError: LocalizedError {
    case permissionDenied
    case engineStartFailed(Error)
    case formatCreationFailed
    case bufferCreationFailed

    var errorDescription: String? {
        switch self {
        case .permissionDenied:
            return "Microphone permission denied"
        case .engineStartFailed(let error):
            return "Failed to start audio engine: \(error.localizedDescription)"
        case .formatCreationFailed:
            return "Failed to create audio format"
        case .bufferCreationFailed:
            return "Failed to create audio buffer"
        }
    }
}
