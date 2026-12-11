// StoryVoice.swift -- DAEDAELUS Kevin's Backyard, v0.4.0 (02026-DEC-04)
// Narration for the experiments, on the AELink Console pattern: one recording per step, nothing synthesised.
//   ~/CLAUDE-CODE/KEVINS-BACKYARD/voices/paul/e1-s1.m4a   (also .wav .mp3 .aiff .caf)
// A step with no recording is simply silent.

import AVFoundation
import Foundation

final class StoryVoice {
    static let shared = StoryVoice()
    private var player: AVAudioPlayer?
    private static let exts = ["m4a", "wav", "mp3", "aiff", "aif", "caf"]

    /// v0.4.1: an installed copy (Install.command writes Resources/source-root.txt) reads its narration from
    /// <that root>/voices/paul; the working tree on the development Mac is the fallback.
    static var folder: URL {
        if let r = Bundle.main.resourceURL?.appendingPathComponent("source-root.txt"),
           let root = try? String(contentsOf: r, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines),
           !root.isEmpty {
            let u = URL(fileURLWithPath: root).appendingPathComponent("voices/paul")
            if FileManager.default.fileExists(atPath: u.path) { return u }
        }
        return FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("CLAUDE-CODE/KEVINS-BACKYARD/voices/paul")
    }

    static func key(_ exp: Int, _ step: Int) -> String { "e\(exp + 1)-s\(step + 1)" }

    static func file(_ key: String) -> URL? {
        for e in exts {
            let u = folder.appendingPathComponent(key + "." + e)
            if FileManager.default.fileExists(atPath: u.path) { return u }
        }
        return nil
    }

    static func recordedCount() -> Int {
        var n = 0
        for (i, exp) in Story.experiments.enumerated() {
            for j in 0..<exp.steps.count where file(key(i, j)) != nil { n += 1 }
        }
        return n
    }

    static func totalSteps() -> Int {
        var n = 0
        for exp in Story.experiments { n += exp.steps.count }
        return n
    }

    func play(_ key: String) {
        stop()
        guard let url = StoryVoice.file(key), let p = try? AVAudioPlayer(contentsOf: url) else { return }
        p.prepareToPlay()
        p.play()
        player = p
    }

    func stop() {
        player?.stop()
        player = nil
    }
}
