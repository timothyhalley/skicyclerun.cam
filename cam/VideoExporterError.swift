//
//  VideoExporterError.swift
//  cam
//
//  Created by Timothy Halley on 1/1/26.
//


import AVFoundation

enum VideoExporterError: Error {
    case noFrames
    case writerFailed
}

struct VideoExporter {
    static func export(frames: [CMSampleBuffer],
                       completion: @escaping (Result<URL, Error>) -> Void) {
        guard !frames.isEmpty else {
            completion(.failure(VideoExporterError.noFrames))
            return
        }

        // Basic assumptions: all frames same format, same dimensions, same timescale.
        let first = frames[0]
        guard let formatDesc = CMSampleBufferGetFormatDescription(first),
              let dimensions = CMVideoFormatDescriptionGetDimensions(formatDesc) as CMVideoDimensions? else {
            completion(.failure(VideoExporterError.writerFailed))
            return
        }

        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("mov")

        do {
            let writer = try AVAssetWriter(outputURL: tempURL, fileType: .mov)

            let settings: [String: Any] = [
                AVVideoCodecKey: AVVideoCodecType.h264,
                AVVideoWidthKey: NSNumber(value: Int(dimensions.width)),
                AVVideoHeightKey: NSNumber(value: Int(dimensions.height))
            ]

            let input = AVAssetWriterInput(mediaType: .video, outputSettings: settings)
            input.expectsMediaDataInRealTime = false

            let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input,
                                                               sourcePixelBufferAttributes: nil)

            guard writer.canAdd(input) else {
                completion(.failure(VideoExporterError.writerFailed))
                return
            }
            writer.add(input)

            writer.startWriting()
            let startTime = CMSampleBufferGetPresentationTimeStamp(first)
            writer.startSession(atSourceTime: startTime)

            let queue = DispatchQueue(label: "VideoExporter.queue")
            input.requestMediaDataWhenReady(on: queue) {
                for buffer in frames {
                    guard input.isReadyForMoreMediaData else { break }
                    guard let pixelBuffer = CMSampleBufferGetImageBuffer(buffer) else { continue }
                    let time = CMSampleBufferGetPresentationTimeStamp(buffer)
                    adaptor.append(pixelBuffer, withPresentationTime: time)
                }
                input.markAsFinished()
                writer.finishWriting {
                    if writer.status == .completed {
                        completion(.success(tempURL))
                    } else {
                        completion(.failure(writer.error ?? VideoExporterError.writerFailed))
                    }
                }
            }
        } catch {
            completion(.failure(error))
        }
    }
}