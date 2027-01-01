import AVFoundation
import Foundation

struct ClipError: LocalizedError {
    let errorDescription: String?
    init(_ message: String) { errorDescription = message }
}

let arguments = CommandLine.arguments
guard arguments.count == 5, let recordingStart = Double(arguments[1]) else {
    throw ClipError("Usage: swift MakeGameplayClip.swift recording-start test.log recording.mov output.mp4")
}
let log = try String(contentsOfFile: arguments[2], encoding: .utf8)
var markers: [String: Double] = [:]
for line in log.split(separator: "\n") {
    if let marker = line.range(of: "LUDO_VIDEO ") {
        let words = line[marker.upperBound...].split(separator: " ")
        if words.count >= 2, let seconds = Double(words[1]) {
            markers[String(words[0])] = seconds - recordingStart
        }
    }
}

let rawVideo = AVURLAsset(url: URL(fileURLWithPath: arguments[3]))
let recordingDuration = try await rawVideo.load(.duration).seconds
guard let source = try await rawVideo.loadTracks(withMediaType: .video).first else {
    throw ClipError("The simulator recording has no video track.")
}
let combined = AVMutableComposition()
guard let track = combined.addMutableTrack(withMediaType: .video,
                                          preferredTrackID: kCMPersistentTrackID_Invalid) else {
    throw ClipError("The video composition couldn't be created.")
}
track.preferredTransform = try await source.load(.preferredTransform)
let cuesURL = URL(fileURLWithPath: arguments[3]).deletingLastPathComponent().appendingPathComponent("gameplay-cues.txt")
let cueLog = try String(contentsOf: cuesURL, encoding: .utf8)
let cues = cueLog.split(separator: "\n").compactMap { line -> (Double, String)? in
    let fields = line.split(separator: " ")
    guard fields.count == 2, let epoch = Double(fields[0]) else { return nil }
    return (epoch - recordingStart, String(fields[1]))
}
var included: Set<String> = []
var insertAt = CMTime.zero
for section in ["normal", "capture", "win"] {
    guard let start = markers["\(section)-start"], let end = markers["\(section)-end"],
          start >= 0, end > start, end <= recordingDuration + 0.5 else {
        throw ClipError("The recording is missing the \(section) gameplay segment.")
    }
    let range = CMTimeRange(
        start: CMTime(seconds: start, preferredTimescale: 600),
        end: CMTime(seconds: min(end, recordingDuration), preferredTimescale: 600)
    )
    try track.insertTimeRange(range, of: source, at: insertAt)
    for (index, cue) in cues.enumerated() where cue.0 >= start && cue.0 < end {
        let directory = URL(fileURLWithPath: "ios/LudoApp/Assets.xcassets/match-sound-\(cue.1).dataset")
        guard let file = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
            .first(where: { ["mp3", "wav"].contains($0.pathExtension) }) else { throw ClipError("Missing sound: \(cue.1)") }
        let sound = AVURLAsset(url: file)
        guard let audio = try await sound.loadTracks(withMediaType: .audio).first,
              let layer = combined.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)
        else { throw ClipError("Couldn't add sound: \(cue.1)") }
        let offset = 0.0
        let nextRepeat = cues.dropFirst(index + 1).first { $0.1 == cue.1 }?.0 ?? end
        let available = try await audio.load(.timeRange)
        let duration = min(available.duration.seconds - offset, min(end, nextRepeat) - cue.0)
        if duration > 0 {
            let audioRange = CMTimeRange(start: CMTimeAdd(available.start, CMTime(seconds: offset, preferredTimescale: 48000)),
                                         duration: CMTime(seconds: duration, preferredTimescale: 48000))
            try layer.insertTimeRange(audioRange, of: audio,
                                      at: insertAt + CMTime(seconds: cue.0 - start, preferredTimescale: 48000))
            included.insert(cue.1)
        }
    }
    insertAt = CMTimeAdd(insertAt, range.duration)
}
guard included.isSuperset(of: ["dice", "step", "capture", "safe", "home", "victory"]) else {
    throw ClipError("The demo is missing an expected roll, movement, or victory sound.")
}
guard let export = AVAssetExportSession(asset: combined, presetName: AVAssetExportPreset1920x1080) else {
    throw ClipError("The gameplay video couldn't be exported.")
}
export.shouldOptimizeForNetworkUse = true
try await export.export(to: URL(fileURLWithPath: arguments[4]), as: .mp4)
print("Exported \(String(format: "%.1f", insertAt.seconds)) seconds of game footage")
