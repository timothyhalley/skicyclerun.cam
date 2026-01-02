import SwiftUI

struct ContentView: View {
    @StateObject private var cameraManager = CameraManager()
    @StateObject private var triggerManager = BluetoothTriggerManager()

    @State private var lastSavedURL: URL?
    @State private var saveError: String?

    var body: some View {
        ZStack {
            CameraPreviewView(cameraManager: cameraManager)
                .ignoresSafeArea()

            VStack {
                Spacer()

                if let url = lastSavedURL {
                    Text("Saved: \(url.lastPathComponent)")
                        .padding(8)
                        .background(.black.opacity(0.6))
                        .foregroundColor(.white)
                        .cornerRadius(8)
                        .padding(.bottom, 4)
                }

                if let error = saveError {
                    Text("Error: \(error)")
                        .padding(8)
                        .background(.red.opacity(0.8))
                        .foregroundColor(.white)
                        .cornerRadius(8)
                        .padding(.bottom, 4)
                }

                HStack(spacing: 16) {
                    Button(cameraManager.isSessionRunning ? "Stop" : "Start") {
                        if cameraManager.isSessionRunning {
                            cameraManager.stop()
                        } else {
                            cameraManager.start()
                        }
                    }
                    .padding()
                    .background(.black.opacity(0.7))
                    .foregroundColor(.white)
                    .cornerRadius(12)

                    Button("Sim Trigger") {
                        triggerManager.simulateTrigger()
                        cameraManager.commitLast30Seconds { result in
                            switch result {
                            case .success(let url):
                                lastSavedURL = url
                                saveError = nil
                            case .failure(let error):
                                saveError = error.localizedDescription
                            }
                        }
                    }
                    .padding()
                    .background(.blue.opacity(0.8))
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
                .padding(.bottom, 32)
            }
            .padding()
        }
    }
}
