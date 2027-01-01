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
let starts = cues.filter { $0.1 == "start" }.map { $0.0 }
guard starts.count == 8, let firstRoll = cues.first(where: { $0.1 == "dice" }),
      let victory = cues.first(where: { $0.1 == "victory" }) else {
    throw ClipError("The recording did not reach all eight game states.")
}
var sections = [(firstRoll.0 - 1.6, starts[1])]
for i in 1..<starts.count {
    let stop = i + 1 == starts.count ? min(victory.0 + 3.5, recordingDuration) : starts[i + 1]
    sections.append((starts[i] + 0.15, stop))
}
for (start, end) in sections {
    guard start >= 0, end > start, end <= recordingDuration + 0.5 else {
        throw ClipError("Gameplay segment falls outside recording.")
    }
    let range = CMTimeRange(
        start: CMTime(seconds: start, preferredTimescale: 600),
        end: CMTime(seconds: min(end, recordingDuration), preferredTimescale: 600)
    )
    try track.insertTimeRange(range, of: source, at: insertAt)
    for (index, cue) in cues.enumerated() where cue.0 >= start && cue.0 < end && !cue.1.hasPrefix("return-") {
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
