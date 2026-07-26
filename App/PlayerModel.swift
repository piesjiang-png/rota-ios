//
//  PlayerModel.swift
//  Rota for iOS
//
//  Wraps the system music player (the Music app's queue), so Rota mirrors
//  and controls whatever Apple Music is playing — no sign-in required.
//

import SwiftUI
import MediaPlayer
import WidgetKit

@MainActor
final class PlayerModel: ObservableObject {

    enum Availability {
        case unknown, denied, ready
    }

    @Published private(set) var availability: Availability = .unknown
    @Published private(set) var title = ""
    @Published private(set) var artist = ""
    @Published private(set) var album = ""
    @Published private(set) var isPlaying = false
    @Published private(set) var duration: Double = 0
    @Published private(set) var position: Double = 0
    @Published private(set) var artwork: UIImage?
    @Published private(set) var artworkBlurred: UIImage?
    @Published var showLyrics = false {
        didSet { if showLyrics { lyrics.ensureLoaded(title: title, artist: artist, album: album, duration: duration) } }
    }
    @Published var isScrubbing = false
    @Published var scrubPosition: Double = 0

    let lyrics = LyricsController()

    private let player = MPMusicPlayerController.systemMusicPlayer
    private var tick: Timer?
    private var lastArtworkKey = ""
    private var isDemo = false

    // MARK: - Lifecycle

    func start() {
        if ProcessInfo.processInfo.environment["ROTA_DEMO"] == "1" {
            startDemo()
            return
        }
        MPMediaLibrary.requestAuthorization { [weak self] status in
            Task { @MainActor in
                guard let self else { return }
                self.availability = (status == .authorized) ? .ready : .denied
                guard status == .authorized else { return }
                self.attach()
            }
        }
    }

    private func attach() {
        player.beginGeneratingPlaybackNotifications()
        let center = NotificationCenter.default
        center.addObserver(forName: .MPMusicPlayerControllerNowPlayingItemDidChange,
                           object: player, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.refresh(trackChanged: true) }
        }
        center.addObserver(forName: .MPMusicPlayerControllerPlaybackStateDidChange,
                           object: player, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.refresh(trackChanged: false) }
        }
        tick = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.updatePosition() }
        }
        refresh(trackChanged: true)
    }

    // MARK: - Demo (App Store screenshots/previews only)

    private func startDemo() {
        isDemo = true
        availability = .ready
        title = DemoContent.title
        artist = DemoContent.artist
        album = DemoContent.album
        duration = DemoContent.duration
        position = DemoContent.startPosition
        isPlaying = true
        if let image = UIImage(named: "DemoCover") {
            artwork = image
            SharedStore.writeCover(image)
            Task.detached(priority: .userInitiated) { [weak self] in
                let blurred = ImageEffects.blurred(image, radius: 32, saturation: 1.35)
                await MainActor.run { [weak self] in self?.artworkBlurred = blurred }
            }
        }
        // Feed the home-screen widgets with the demo track too.
        SharedStore.writeNowPlaying(SharedNowPlaying(
            title: title, artist: artist, album: album,
            playing: true, duration: duration, position: position, updatedAt: Date()
        ))
        WidgetCenter.shared.reloadTimelines(ofKind: SharedStore.widgetKind)
        lyrics.loadDemo(DemoContent.lines)
        if ProcessInfo.processInfo.environment["ROTA_DEMO_SCREEN"] == "lyrics" {
            showLyrics = true
        }
        if ProcessInfo.processInfo.environment["ROTA_DEMO_AUTOLYRICS"] == "1" {
            DispatchQueue.main.asyncAfter(deadline: .now() + 8) { [weak self] in
                self?.showLyrics = true
            }
        }
        tick = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.isPlaying else { return }
                self.position = min(self.position + 0.25, self.duration)
            }
        }
    }

    // MARK: - State

    private func refresh(trackChanged: Bool) {
        let item = player.nowPlayingItem
        title = item?.title ?? ""
        artist = item?.artist ?? ""
        album = item?.albumTitle ?? ""
        duration = item?.playbackDuration ?? 0
        isPlaying = player.playbackState == .playing
        updatePosition()

        let key = "\(item?.persistentID ?? 0)|\(title)"
        if trackChanged || key != lastArtworkKey {
            lastArtworkKey = key
            loadArtwork(for: item)
            lyrics.trackDidChange(title: title, artist: artist, album: album,
                                  duration: duration, loadNow: showLyrics)
        }
        publishToWidget()
    }

    private func updatePosition() {
        guard !isScrubbing else { return }
        position = player.currentPlaybackTime
    }

    private func loadArtwork(for item: MPMediaItem?) {
        if let image = item?.artwork?.image(at: CGSize(width: 800, height: 800)) {
            setArtwork(image)
            return
        }
        // Streaming tracks sometimes carry no artwork — resolve from
        // Apple's catalogue (same fallback as Rota for macOS).
        let key = lastArtworkKey
        let queryTitle = title
        let queryArtist = artist
        let queryAlbum = album
        artwork = nil
        artworkBlurred = nil
        Task { [weak self] in
            let image = await ITunesArtworkService.fetch(artist: queryArtist, album: queryAlbum, title: queryTitle)
            await MainActor.run { [weak self] in
                guard let self, self.lastArtworkKey == key, let image else { return }
                self.setArtwork(image)
            }
        }
    }

    private func setArtwork(_ image: UIImage) {
        artwork = image
        SharedStore.writeCover(image)
        Task.detached(priority: .userInitiated) { [weak self] in
            let blurred = ImageEffects.blurred(image, radius: 32, saturation: 1.35)
            await MainActor.run { [weak self] in
                self?.artworkBlurred = blurred
            }
        }
    }

    // MARK: - Widget

    private func publishToWidget() {
        let info = SharedNowPlaying(
            title: title, artist: artist, album: album,
            playing: isPlaying, duration: duration, position: position,
            updatedAt: Date()
        )
        if info.hasTrack {
            SharedStore.writeNowPlaying(info)
        }
        WidgetCenter.shared.reloadTimelines(ofKind: SharedStore.widgetKind)
    }

    // MARK: - Controls

    func togglePlayPause() {
        if isDemo {
            isPlaying.toggle()
            return
        }
        if isPlaying { player.pause() } else { player.play() }
        isPlaying.toggle()
    }

    func next() {
        guard !isDemo else { position = 0; return }
        player.skipToNextItem()
    }

    func previous() {
        guard !isDemo else { position = 0; return }
        player.skipToPreviousItem()
    }

    func seek(to seconds: Double) {
        let clamped = max(0, min(seconds, max(0, duration)))
        position = clamped
        guard !isDemo else { return }
        player.currentPlaybackTime = clamped
    }
}

// MARK: - Blur baking (CoreImage, mirrors the macOS approach)

enum ImageEffects {

    static func blurred(_ image: UIImage, radius: Double, saturation: Double) -> UIImage? {
        guard let input = CIImage(image: image) else { return nil }
        let maxDimension = max(input.extent.width, input.extent.height)
        guard maxDimension > 0 else { return nil }
        let scale = min(1, 720 / maxDimension)
        let scaled = input.transformed(by: CGAffineTransform(scaleX: scale, y: scale))

        guard let colorFilter = CIFilter(name: "CIColorControls"),
              let blurFilter = CIFilter(name: "CIGaussianBlur")
        else { return nil }
        colorFilter.setValue(scaled, forKey: kCIInputImageKey)
        colorFilter.setValue(saturation, forKey: kCIInputSaturationKey)
        guard let saturated = colorFilter.outputImage else { return nil }
        blurFilter.setValue(saturated.clampedToExtent(), forKey: kCIInputImageKey)
        blurFilter.setValue(radius, forKey: kCIInputRadiusKey)
        guard let output = blurFilter.outputImage else { return nil }

        let context = CIContext(options: [.useSoftwareRenderer: false])
        guard let cg = context.createCGImage(output, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cg)
    }
}

// MARK: - iTunes Search fallback artwork

enum ITunesArtworkService {

    private struct SearchResponse: Codable {
        struct Item: Codable { var artworkUrl100: String? }
        var results: [Item]
    }

    static func fetch(artist: String, album: String, title: String) async -> UIImage? {
        let country = Locale.current.region?.identifier ?? "US"
        if !artist.isEmpty, !title.isEmpty,
           let image = await search(term: "\(artist) \(title)", entity: "song", country: country) {
            return image
        }
        if !artist.isEmpty, !album.isEmpty,
           let image = await search(term: "\(artist) \(album)", entity: "album", country: country) {
            return image
        }
        return nil
    }

    private static func search(term: String, entity: String, country: String) async -> UIImage? {
        var components = URLComponents(string: "https://itunes.apple.com/search")!
        components.queryItems = [
            URLQueryItem(name: "term", value: term),
            URLQueryItem(name: "entity", value: entity),
            URLQueryItem(name: "country", value: country),
            URLQueryItem(name: "limit", value: "3")
        ]
        guard let url = components.url,
              let (data, response) = try? await URLSession.shared.data(from: url),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let decoded = try? JSONDecoder().decode(SearchResponse.self, from: data)
        else { return nil }

        for item in decoded.results {
            guard let thumb = item.artworkUrl100 else { continue }
            let hiRes = thumb.replacingOccurrences(of: "100x100", with: "600x600")
            guard let artURL = URL(string: hiRes),
                  let (imageData, imageResponse) = try? await URLSession.shared.data(from: artURL),
                  (imageResponse as? HTTPURLResponse)?.statusCode == 200,
                  let image = UIImage(data: imageData)
            else { continue }
            return image
        }
        return nil
    }
}
