import SwiftUI
import AVFoundation

final class CameraSession: NSObject, AVCaptureMetadataOutputObjectsDelegate {
    let capture = AVCaptureSession()
    private let queue = DispatchQueue(label: "prolet.camera")
    private let onCode: (String) -> Void
    private let onError: (String) -> Void
    private var active = false

    init(onCode: @escaping (String) -> Void, onError: @escaping (String) -> Void) {
        self.onCode = onCode
        self.onError = onError
    }

    func start() {
        queue.async { self.active = true }
        AVCaptureDevice.requestAccess(for: .video) { [weak self] allowed in
            guard let self else { return }
            self.queue.async {
                guard self.active else { return }
                guard allowed else {
                    self.fail("Разрешите доступ к камере для «Пролёта» в настройках iPhone.")
                    return
                }
                let output = AVCaptureMetadataOutput()
                guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
                      let input = try? AVCaptureDeviceInput(device: camera),
                      self.capture.canAddInput(input), self.capture.canAddOutput(output) else {
                    self.fail("Камера недоступна. Закройте другие приложения камеры и повторите.")
                    return
                }
                self.capture.addInput(input)
                self.capture.addOutput(output)
                guard output.availableMetadataObjectTypes.contains(.qr) else {
                    self.fail("Распознавание QR-кодов недоступно.")
                    return
                }
                output.setMetadataObjectsDelegate(self, queue: .main)
                output.metadataObjectTypes = [.qr]
                self.capture.startRunning()
            }
        }
    }
    private func fail(_ message: String) {
        DispatchQueue.main.async { self.onError(message) }
    }
    func stop() {
        queue.async {
            self.active = false
            self.capture.stopRunning()
        }
    }
    func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput objects: [AVMetadataObject], from connection: AVCaptureConnection) {
        for case let code as AVMetadataMachineReadableCodeObject in objects {
            if let text = code.stringValue { onCode(text) }
        }
    }
}

struct Camera: UIViewRepresentable {
    final class Preview: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
    }
    let onCode: (String) -> Void
    let onError: (String) -> Void
    func makeCoordinator() -> CameraSession { CameraSession(onCode: onCode, onError: onError) }
    func makeUIView(context: Context) -> Preview {
        let view = Preview()
        let preview = view.layer as! AVCaptureVideoPreviewLayer
        preview.session = context.coordinator.capture
        preview.videoGravity = .resizeAspectFill
        context.coordinator.start()
        return view
    }
    func updateUIView(_ uiView: Preview, context: Context) {}
    static func dismantleUIView(_ uiView: Preview, coordinator: CameraSession) { coordinator.stop() }
}
