//
//  CameraManager.swift
//  cam
//
//  Created by Timothy Halley on 1/1/26.
//


import AVFoundation
import Combine

final class CameraManager: NSObject, ObservableObject {
    enum CameraState {
        case idle
        case running
        case error(String)
    }

    @Published var state: CameraState = .idle
    @Published var isSessionRunning: Bool = false

    let session = AVCaptureSession()
    private let sessionQueue = DispatchQueue(label: "CameraManager.sessionQueue")
    private let videoOutput = AVCaptureVideoDataOutput()

    private let rollingBuffer: RollingBuffer

    init(rollingBuffer: RollingBuffer = RollingBuffer(maxDuration: 30.0)) {
        self.rollingBuffer = rollingBuffer
        super.init()
        configureSession()
    }

    private func configureSession() {
        sessionQueue.async {
            self.session.beginConfiguration()
            self.session.sessionPreset = .high

            // Input
            guard let device = AVCaptureDevice.default(.builtInWideAngleCamera,
                                                       for: .video,
                                                       position: .back),
                  let input = try? AVCaptureDeviceInput(device: device),
                  self.session.canAddInput(input) else {
                DispatchQueue.main.async {
                    self.state = .error("Unable to configure camera input.")
                }
                self.session.commitConfiguration()
                return
            }
            self.session.addInput(input)

            // Output
            self.videoOutput.setSampleBufferDelegate(self, queue: self.sessionQueue)
            self.videoOutput.alwaysDiscardsLateVideoFrames = true

            guard self.session.canAddOutput(self.videoOutput) else {
                DispatchQueue.main.async {
                    self.state = .error("Unable to configure video output.")
                }
                self.session.commitConfiguration()
                return
            }
            self.session.addOutput(self.videoOutput)

            if let connection = self.videoOutput.connection(with: .video),
               connection.isVideoOrientationSupported {
                connection.videoOrientation = .portrait
            }

            self.session.commitConfiguration()
        }
    }

    func start() {
        sessionQueue.async {
            guard !self.session.isRunning else { return }
            self.rollingBuffer.reset()
            self.session.startRunning()
            DispatchQueue.main.async {
                self.isSessionRunning = true
                self.state = .running
            }
        }
    }

    func stop() {
        sessionQueue.async {
            guard self.session.isRunning else { return }
            self.session.stopRunning()
            DispatchQueue.main.async {
                self.isSessionRunning = false
                self.state = .idle
            }
        }
    }

    /// Called when Bluetooth trigger fires.
    func commitLast30Seconds(completion: @escaping (Result<URL, Error>) -> Void) {
            let frames = rollingBuffer.snapshot()

            VideoExporter.export(frames: frames) { result in
                DispatchQueue.main.async {
                    completion(result)
                }
            }
        }
    }

    // MARK: - AVCaptureVideoDataOutputSampleBufferDelegate
extension CameraManager: AVCaptureVideoDataOutputSampleBufferDelegate {

    nonisolated func captureOutput(_ output: AVCaptureOutput,
                                   didOutput sampleBuffer: CMSampleBuffer,
                                   from connection: AVCaptureConnection) {
        rollingBuffer.append(sampleBuffer)
    }
}
