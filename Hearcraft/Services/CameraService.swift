import AVFoundation
import Combine
import CoreImage
import Foundation

@MainActor
final class CameraService: NSObject, ObservableObject {
    let objectWillChange = ObservableObjectPublisher()
    @Published var isRunning: Bool = false
    @Published var hasPermission: Bool = false

    var onFrameCaptured: ((Data) -> Void)?

    private let session = AVCaptureSession()
    private let output = AVCaptureVideoDataOutput()
    private let sessionQueue = DispatchQueue(label: "hearcraft.camera.session")
    private let outputQueue = DispatchQueue(label: "hearcraft.camera.output")
    private let ciContext = CIContext()

    private var lastFrameTime = Date.distantPast
    private let minFrameInterval: TimeInterval = 1.0

    var previewSession: AVCaptureSession {
        session
    }

    func requestPermission() async -> Bool {
        let status = AVCaptureDevice.authorizationStatus(for: .video)

        switch status {
        case .authorized:
            hasPermission = true
            return true
        case .notDetermined:
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            hasPermission = granted
            return granted
        case .denied, .restricted:
            hasPermission = false
            return false
        @unknown default:
            hasPermission = false
            return false
        }
    }

    func start() throws {
        guard hasPermission else {
            throw CameraError.permissionDenied
        }

        if session.isRunning {
            isRunning = true
            return
        }

        sessionQueue.sync {
            if session.inputs.isEmpty {
                configureSession()
            }
            session.startRunning()
        }

        isRunning = true
    }

    func stop() {
        sessionQueue.sync {
            if session.isRunning {
                session.stopRunning()
            }
        }
        isRunning = false
    }

    private func configureSession() {
        session.beginConfiguration()
        session.sessionPreset = .vga640x480

        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: device) else {
            session.commitConfiguration()
            return
        }

        if session.canAddInput(input) {
            session.addInput(input)
        }

        output.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
        ]
        output.alwaysDiscardsLateVideoFrames = true
        output.setSampleBufferDelegate(self, queue: outputQueue)

        if session.canAddOutput(output) {
            session.addOutput(output)
        }

        if let connection = output.connection(with: .video), connection.isVideoOrientationSupported {
            connection.videoOrientation = .portrait
        }

        session.commitConfiguration()
    }

    private func handleSampleBuffer(_ sampleBuffer: CMSampleBuffer) {
        let now = Date()
        guard now.timeIntervalSince(lastFrameTime) >= minFrameInterval else { return }
        lastFrameTime = now

        guard let imageBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let ciImage = CIImage(cvImageBuffer: imageBuffer)

        guard let jpegData = ciContext.jpegRepresentation(
            of: ciImage,
            colorSpace: CGColorSpaceCreateDeviceRGB(),
            options: [
                kCGImageDestinationLossyCompressionQuality as CIImageRepresentationOption: 0.6
            ]
        ) else {
            return
        }

        Task { @MainActor [weak self] in
            self?.onFrameCaptured?(jpegData)
        }
    }
}

extension CameraService: AVCaptureVideoDataOutputSampleBufferDelegate {
    nonisolated func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        Task { @MainActor [weak self] in
            self?.handleSampleBuffer(sampleBuffer)
        }
    }
}

enum CameraError: LocalizedError {
    case permissionDenied

    var errorDescription: String? {
        switch self {
        case .permissionDenied:
            return "Camera permission denied"
        }
    }
}
