//
//  DemoMode.swift
//  Rota for iOS
//
//  A self-contained demo state used ONLY for App Store screenshots and
//  previews (launch env ROTA_DEMO=1). The track, cover and lyrics are
//  original works created for Rota — nothing copyrighted.
//

import Foundation

enum DemoContent {

    static let title = "Midnight Echoes"
    static let artist = "Neon Drift"
    static let album = "After Hours"
    static let duration: Double = 214
    static let startPosition: Double = 41

    /// Original placeholder lyrics (written for Rota — safe to display).
    static let lines: [LyricLine] = {
        let raw: [(Double, String)] = [
            (28, "City lights are calling out my name"),
            (34, "We drift along the neon stream"),
            (40, "Every heartbeat echoes in the rain"),
            (46, "Down these midnight streets we dream"),
            (52, "Hold the night together, you and I"),
            (58, "Like it's ours alone to keep"),
            (64, "Chasing all the colours in the sky"),
            (70, "While the city falls asleep"),
            (78, "Midnight echoes, calling us home"),
            (84, "Midnight echoes, never alone"),
            (90, "We glow, we glow"),
            (96, "Where the silence meets the sound"),
            (102, "We glow, we glow"),
            (108, "Lost together, finally found")
        ]
        return raw.enumerated().map { LyricLine(id: $0.offset, time: $0.element.0, text: $0.element.1) }
    }()
}
