//
//  Lyrics.swift
//  Rota for iOS — synced lyrics from LRCLIB (lrclib.net).
//  Ported from Rota for macOS; only track metadata ever leaves the device.
//

import Foundation

struct LyricLine: Equatable, Identifiable {
    let id: Int
    let time: Double
    let text: String
}

@MainActor
final class LyricsController: ObservableObject {

    enum State: Equatable {
        case idle, loading
        case synced([LyricLine])
        case plain([String])
        case instrumental
        case unavailable
    }

    @Published private(set) var state: State = .idle

    private var loadedKey: String?
    private var currentTask: Task<Void, Never>?

    func trackDidChange(title: String, artist: String, album: String, duration: Double, loadNow: Bool) {
        currentTask?.cancel()
        loadedKey = nil
        state = .idle
        if loadNow {
            ensureLoaded(title: title, artist: artist, album: album, duration: duration)
        }
    }

    /// Demo mode: inject synced lines directly (App Store previews).
    func loadDemo(_ lines: [LyricLine]) {
        loadedKey = "demo"
        state = .synced(lines)
    }

    func ensureLoaded(title: String, artist: String, album: String, duration: Double) {
        guard loadedKey != "demo" else { return }
        guard !title.isEmpty else {
            state = .unavailable
            return
        }
        let key = "\(title)|\(artist)|\(Int(duration))"
        guard loadedKey != key else { return }
        loadedKey = key
        state = .loading
        currentTask?.cancel()
        currentTask = Task { [weak self] in
            let result = await LyricsService.fetch(title: title, artist: artist, album: album, duration: duration)
            guard !Task.isCancelled else { return }
            guard let self, self.loadedKey == key else { return }
            self.state = result
        }
    }
}

enum LyricsService {

    struct LRCRecord: Codable {
        var duration: Double?
        var instrumental: Bool?
        var plainLyrics: String?
        var syncedLyrics: String?
    }

    private static let userAgent = "Rota-iOS/1.0 (+https://github.com/aalemoro/Rota-iOS)"

    static func fetch(title: String, artist: String, album: String, duration: Double) async -> LyricsController.State {
        if let record = await getExact(title: title, artist: artist, album: album, duration: duration) {
            return interpret(record, duration: duration)
        }
        if let record = await search(title: title, artist: artist, duration: duration) {
            return interpret(record, duration: duration)
        }
        return .unavailable
    }

    private static func interpret(_ record: LRCRecord, duration: Double) -> LyricsController.State {
        if record.instrumental == true { return .instrumental }
        if let synced = record.syncedLyrics, !synced.isEmpty {
            let lines = parseLRC(synced)
            if !lines.isEmpty { return .synced(lines) }
        }
        if let plain = record.plainLyrics, !plain.isEmpty {
            let lines = plain.components(separatedBy: .newlines)
                .map { $0.trimmingCharacters(in: .whitespaces) }
            if lines.contains(where: { !$0.isEmpty }) { return .plain(lines) }
        }
        return .unavailable
    }

    private static func getExact(title: String, artist: String, album: String, duration: Double) async -> LRCRecord? {
        var components = URLComponents(string: "https://lrclib.net/api/get")!
        components.queryItems = [
            URLQueryItem(name: "track_name", value: title),
            URLQueryItem(name: "artist_name", value: artist),
            URLQueryItem(name: "album_name", value: album),
            URLQueryItem(name: "duration", value: String(Int(duration.rounded())))
        ]
        guard let url = components.url,
              let (data, response) = try? await perform(url),
              response.statusCode == 200,
              let record = try? JSONDecoder().decode(LRCRecord.self, from: data)
        else { return nil }
        return record
    }

    private static func search(title: String, artist: String, duration: Double) async -> LRCRecord? {
        var components = URLComponents(string: "https://lrclib.net/api/search")!
        components.queryItems = [
            URLQueryItem(name: "track_name", value: title),
            URLQueryItem(name: "artist_name", value: artist)
        ]
        guard let url = components.url,
              let (data, response) = try? await perform(url),
              response.statusCode == 200,
              let records = try? JSONDecoder().decode([LRCRecord].self, from: data),
              !records.isEmpty
        else { return nil }

        let scored = records.sorted { a, b in
            let aSynced = (a.syncedLyrics?.isEmpty == false) ? 0 : 1
            let bSynced = (b.syncedLyrics?.isEmpty == false) ? 0 : 1
            if aSynced != bSynced { return aSynced < bSynced }
            return abs((a.duration ?? 0) - duration) < abs((b.duration ?? 0) - duration)
        }
        if let best = scored.first {
            if best.syncedLyrics?.isEmpty == false, abs((best.duration ?? 0) - duration) > 4 {
                var demoted = best
                demoted.syncedLyrics = nil
                return demoted
            }
            return best
        }
        return nil
    }

    private static func perform(_ url: URL) async throws -> (Data, HTTPURLResponse) {
        var request = URLRequest(url: url)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 12
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        return (data, http)
    }

    static func parseLRC(_ text: String) -> [LyricLine] {
        guard let regex = try? NSRegularExpression(
            pattern: "\\[(\\d{1,2}):(\\d{1,2})(?:[.:](\\d{1,3}))?\\]"
        ) else { return [] }

        var entries: [(Double, String)] = []
        for rawLine in text.components(separatedBy: .newlines) {
            let ns = rawLine as NSString
            let matches = regex.matches(in: rawLine, range: NSRange(location: 0, length: ns.length))
            guard !matches.isEmpty else { continue }
            let lastRange = matches[matches.count - 1].range
            let content = ns.substring(from: lastRange.location + lastRange.length)
                .trimmingCharacters(in: .whitespaces)
            guard !content.isEmpty else { continue }
            for match in matches {
                let minutes = Double(ns.substring(with: match.range(at: 1))) ?? 0
                let seconds = Double(ns.substring(with: match.range(at: 2))) ?? 0
                var fraction = 0.0
                if match.range(at: 3).location != NSNotFound {
                    let fracString = ns.substring(with: match.range(at: 3))
                    if let value = Double(fracString) {
                        fraction = value / pow(10, Double(fracString.count))
                    }
                }
                entries.append((minutes * 60 + seconds + fraction, content))
            }
        }
        entries.sort { $0.0 < $1.0 }
        return entries.enumerated().map { LyricLine(id: $0.offset, time: $0.element.0, text: $0.element.1) }
    }
}
