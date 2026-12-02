import AVFoundation
import SwiftUI
import UIKit

/// Owns the capture session, takes photos and reports live face position for framing hints.
final class CameraController: NSObject, ObservableObject {
    enum State: Equatable { case idle, running, unauthorized, unavailable }

    @Published private(set) var state: State = .idle
    @Published private(set) var position: AVCaptureDevice.Position = .front
    @Published private(set) var isCapturing = false
    /// Face bounds in preview-layer coordinates.
    @Published private(set) var faceRect: CGRect?
    @Published private(set) var faceRoll: Double = 0
    @Published private(set) var faceYaw: Double = 0

    let session = AVCaptureSession()
    weak var previewLayer: AVCaptureVideoPreviewLayer?

    private let sessionQueue = DispatchQueue(label: "app.passportphoto.camera")
    private let photoOutput = AVCapturePhotoOutput()
    private let metadataOutput = AVCaptureMetadataOutput()
    private var input: AVCaptureDeviceInput?
    private var isConfigured = false
    private var captureCompletion: ((UIImage?) -> Void)?

    func start() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            run()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async { granted ? self.run() : (self.state = .unauthorized) }
            }
        default:
            state = .unauthorized
        }
    }

    func stop() {
        sessionQueue.async {
            if self.session.isRunning { self.session.stopRunning() }
        }
    }

    func flip() {
        let next: AVCaptureDevice.Position = position == .front ? .back : .front
        sessionQueue.async {
            guard let device = Self.device(for: next),
                  let newInput = try? AVCaptureDeviceInput(device: device) else { return }
            self.session.beginConfiguration()
            if let current = self.input { self.session.removeInput(current) }
            if self.session.canAddInput(newInput) {
                self.session.addInput(newInput)
                self.input = newInput
            } else if let current = self.input {
                self.session.addInput(current)
            }
            self.applyPortraitRotation()
            self.session.commitConfiguration()
            DispatchQueue.main.async {
                self.position = next
                self.faceRect = nil
            }
        }
    }

    func capture(completion: @escaping (UIImage?) -> Void) {
        guard state == .running, !isCapturing else { return }
        isCapturing = true
        captureCompletion = completion
        sessionQueue.async {
            let settings = AVCapturePhotoSettings()
            settings.photoQualityPrioritization = .quality
            self.photoOutput.capturePhoto(with: settings, delegate: self)
        }
    }

    // MARK: Private

    private func run() {
        sessionQueue.async {
            if !self.isConfigured {
                guard self.configure() else {
                    DispatchQueue.main.async { self.state = .unavailable }
                    return
                }
                self.isConfigured = true
            }
            if !self.session.isRunning { self.session.startRunning() }
            DispatchQueue.main.async { self.state = .running }
        }
    }

    private func configure() -> Bool {
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        session.sessionPreset = .photo

        guard let device = Self.device(for: position),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input),
              session.canAddOutput(photoOutput) else { return false }

        session.addInput(input)
        self.input = input
        session.addOutput(photoOutput)
        photoOutput.maxPhotoQualityPrioritization = .quality

        if session.canAddOutput(metadataOutput) {
            session.addOutput(metadataOutput)
            metadataOutput.setMetadataObjectsDelegate(self, queue: .main)
            if metadataOutput.availableMetadataObjectTypes.contains(.face) {
                metadataOutput.metadataObjectTypes = [.face]
            }
        }
        applyPortraitRotation()
        return true
    }

    private func applyPortraitRotation() {
        if let connection = photoOutput.connection(with: .video), connection.isVideoRotationAngleSupported(90) {
            connection.videoRotationAngle = 90
        }
    }

    private static func device(for position: AVCaptureDevice.Position) -> AVCaptureDevice? {
        AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position)
    }
}

extension CameraController: AVCapturePhotoCaptureDelegate {
    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        let image = photo.fileDataRepresentation().flatMap(UIImage.init(data:))
        DispatchQueue.main.async {
            self.isCapturing = false
            self.captureCompletion?(image)
            self.captureCompletion = nil
        }
    }
}

extension CameraController: AVCaptureMetadataOutputObjectsDelegate {
    func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject],
                        from connection: AVCaptureConnection) {
        let faces = metadataObjects.compactMap { $0 as? AVMetadataFaceObject }
        guard let face = faces.max(by: { $0.bounds.width * $0.bounds.height < $1.bounds.width * $1.bounds.height }),
              let converted = previewLayer?.transformedMetadataObject(for: face) else {
            faceRect = nil
            return
        }
        faceRect = converted.bounds
        // Metadata angles are relative to the sensor (landscape); fold into ±45°.
        faceRoll = face.hasRollAngle ? Double(face.rollAngle).remainder(dividingBy: 90) : 0
        faceYaw = face.hasYawAngle ? Double(face.yawAngle).remainder(dividingBy: 360) : 0
    }
}

/// Live camera feed.
struct CameraPreview: UIViewRepresentable {
    let controller: CameraController

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = controller.session
        view.previewLayer.videoGravity = .resizeAspectFill
        controller.previewLayer = view.previewLayer
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {}

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        // swiftlint:disable:next force_cast
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }
}
