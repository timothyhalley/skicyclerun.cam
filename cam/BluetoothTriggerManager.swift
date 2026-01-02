//
//  BluetoothTriggerManager.swift
//  cam
//
//  Created by Timothy Halley on 1/1/26.
//


import Foundation
import Combine
import CoreBluetooth

final class BluetoothTriggerManager: NSObject, ObservableObject {
    @Published var triggerReceived: Bool = false

    // Placeholder for now – you’ll wire this to a real BLE device or Watch later.
    // For now, we expose a manual trigger for testing.

    func simulateTrigger() {
        triggerReceived = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.triggerReceived = false
        }
    }

    // CoreBluetooth scaffolding can go here later.
}