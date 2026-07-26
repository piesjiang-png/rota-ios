//
//  SharedStore.swift
//  Rota for iOS — shared between the app and the widget extension.
//

import Foundation
import UIKit

struct SharedNowPlaying: Codable {
    var title: String
    var artist: String
    var album: String
    var playing: Bool
    var duration: Double
    var position: Double
    var updatedAt: Date

    var hasTrack: Bool { !title.isEmpty }
}

enum SharedStore {

    static let groupID = "group.io.github.aalemoro.rota"
    static let widgetKind = "RotaNowPlayingiOS"

    static var containerURL: URL {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupID)
            ?? FileManager.default.temporaryDirectory
    }

    private static var nowPlayingURL: URL { containerURL.appendingPathComponent("nowplaying.json") }
    private static var coverURL: URL { containerURL.appendingPathComponent("cover.jpg") }

    static func writeNowPlaying(_ info: SharedNowPlaying) {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        guard let data = try? encoder.encode(info) else { return }
        try? data.write(to: nowPlayingURL, options: .atomic)
    }

    static func readNowPlaying() -> SharedNowPlaying? {
        guard let data = try? Data(contentsOf: nowPlayingURL) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        return try? decoder.decode(SharedNowPlaying.self, from: data)
    }

    static func writeCover(_ image: UIImage) {
        guard let data = image.jpegData(compressionQuality: 0.85) else { return }
        try? data.write(to: coverURL, options: .atomic)
    }

    static func readCover() -> UIImage? {
        guard let data = try? Data(contentsOf: coverURL) else { return nil }
        return UIImage(data: data)
    }
}
