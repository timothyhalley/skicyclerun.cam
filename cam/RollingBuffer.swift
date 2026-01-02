//
//  RollingBuffer.swift
//  cam
//
//  Created by Timothy Halley on 1/1/26.
//


import AVFoundation

nonisolated final class RollingBuffer: @unchecked Sendable {
    private let maxDuration: TimeInterval
    private var buffers: [CMSampleBuffer] = []
    private let lock = NSLock()

    init(maxDuration: TimeInterval) {
        self.maxDuration = maxDuration
    }

    func reset() {
        lock.lock()
        buffers.removeAll()
        lock.unlock()
    }

    nonisolated func append(_ sampleBuffer: CMSampleBuffer) {
        guard let pts = CMSampleBufferGetPresentationTimeStamp(sampleBuffer).seconds as Double? else { return }

        lock.lock()
        buffers.append(sampleBuffer)

        // Drop old frames beyond maxDuration
        let cutoff = pts - maxDuration
        buffers.removeAll { buffer in
            let t = CMSampleBufferGetPresentationTimeStamp(buffer).seconds
            return t < cutoff
        }
        lock.unlock()
    }

    func snapshot() -> [CMSampleBuffer] {
        lock.lock()
        let copy = buffers
        lock.unlock()
        return copy
    }
}
