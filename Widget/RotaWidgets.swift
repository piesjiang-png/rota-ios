//
//  RotaWidgets.swift
//  Rota for iOS — home screen & lock screen widgets.
//
//  Buttons control the system music player directly via App Intents.
//

import WidgetKit
import SwiftUI
import AppIntents
import MediaPlayer

@main
struct RotaWidgets: WidgetBundle {
    var body: some Widget {
        RotaNowPlayingWidget()
    }
}

// MARK: - Timeline

struct Entry: TimelineEntry {
    let date: Date
    let info: SharedNowPlaying?
    let cover: UIImage?
}

struct Provider: TimelineProvider {

    func placeholder(in context: Context) -> Entry {
        Entry(date: Date(), info: nil, cover: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        completion(current())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        completion(Timeline(entries: [current()], policy: .never))
    }

    private func current() -> Entry {
        Entry(date: Date(), info: SharedStore.readNowPlaying(), cover: SharedStore.readCover())
    }
}

// MARK: - Intents

struct PlayPauseIntent: AppIntent {
    static var title: LocalizedStringResource = "Play / Pause"
    func perform() async throws -> some IntentResult {
        let player = MPMusicPlayerController.systemMusicPlayer
        if player.playbackState == .playing { player.pause() } else { player.play() }
        WidgetCenter.shared.reloadTimelines(ofKind: SharedStore.widgetKind)
        return .result()
    }
}

struct NextIntent: AppIntent {
    static var title: LocalizedStringResource = "Next Track"
    func perform() async throws -> some IntentResult {
        MPMusicPlayerController.systemMusicPlayer.skipToNextItem()
        WidgetCenter.shared.reloadTimelines(ofKind: SharedStore.widgetKind)
        return .result()
    }
}

struct PreviousIntent: AppIntent {
    static var title: LocalizedStringResource = "Previous Track"
    func perform() async throws -> some IntentResult {
        MPMusicPlayerController.systemMusicPlayer.skipToPreviousItem()
        WidgetCenter.shared.reloadTimelines(ofKind: SharedStore.widgetKind)
        return .result()
    }
}

// MARK: - Widget

struct RotaNowPlayingWidget: Widget {

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: SharedStore.widgetKind, provider: Provider()) { entry in
            WidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    if let cover = entry.cover {
                        Image(uiImage: cover)
                            .resizable()
                            .scaledToFill()
                            .overlay(
                                LinearGradient(
                                    stops: [
                                        .init(color: .black.opacity(0), location: 0.35),
                                        .init(color: .black.opacity(0.55), location: 1)
                                    ],
                                    startPoint: .top, endPoint: .bottom
                                )
                            )
                    } else {
                        LinearGradient(
                            colors: [
                                Color(red: 0.13, green: 0.15, blue: 0.27),
                                Color(red: 0.07, green: 0.07, blue: 0.15)
                            ],
                            startPoint: .topLeading, endPoint: .bottomTrailing
                        )
                    }
                }
        }
        .configurationDisplayName("Now Playing")
        .description("Apple Music at a glance — cover, track and controls.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }
}

struct WidgetView: View {

    @Environment(\.widgetFamily) private var family
    let entry: Entry

    private var info: SharedNowPlaying? { entry.info }

    var body: some View {
        if family == .systemLarge {
            largeBody
        } else {
            compactBody
        }
    }

    // Mirrors the macOS large widget: cover-first, glass info at the bottom.
    private var largeBody: some View {
        VStack(alignment: .leading, spacing: 10) {
            Spacer(minLength: 0)
            if info?.hasTrack == true {
                VStack(alignment: .leading, spacing: 2) {
                    Text(info?.title ?? "")
                        .font(.system(size: 19, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(info?.artist ?? "")
                        .font(.system(size: 13.5))
                        .foregroundStyle(.white.opacity(0.65))
                        .lineLimit(1)
                }
                progressLine
                HStack(spacing: 38) {
                    Button(intent: PreviousIntent()) {
                        Image(systemName: "backward.fill")
                            .font(.system(size: 19, weight: .semibold))
                    }
                    .buttonStyle(.plain)
                    Button(intent: PlayPauseIntent()) {
                        Image(systemName: info?.playing == true ? "pause.fill" : "play.fill")
                            .font(.system(size: 27, weight: .semibold))
                            .frame(width: 34)
                    }
                    .buttonStyle(.plain)
                    Button(intent: NextIntent()) {
                        Image(systemName: "forward.fill")
                            .font(.system(size: 19, weight: .semibold))
                    }
                    .buttonStyle(.plain)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
            } else {
                emptyBadge
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(17)
        .shadow(color: .black.opacity(0.4), radius: 6, y: 1)
    }

    private var progressLine: some View {
        let duration = info?.duration ?? 0
        let position = info?.position ?? 0
        let fraction = duration > 0 ? max(0, min(1, position / duration)) : 0
        return GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.28)).frame(height: 3.5)
                Capsule().fill(.white.opacity(0.92))
                    .frame(width: max(3.5, geo.size.width * fraction), height: 3.5)
            }
            .frame(height: geo.size.height)
        }
        .frame(height: 8)
    }

    private var emptyBadge: some View {
        VStack(alignment: .leading, spacing: 3) {
            Image(systemName: "music.note")
                .font(.system(size: 18, weight: .light))
                .foregroundStyle(.white.opacity(0.6))
            Text("Rota")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.white.opacity(0.9))
        }
    }

    private var compactBody: some View {
        VStack(alignment: .leading, spacing: 6) {
            Spacer(minLength: 0)
            if info?.hasTrack == true {
                VStack(alignment: .leading, spacing: 1) {
                    Text(info?.title ?? "")
                        .font(.system(size: family == .systemSmall ? 13 : 15, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(info?.artist ?? "")
                        .font(.system(size: family == .systemSmall ? 10.5 : 11.5))
                        .foregroundStyle(.white.opacity(0.65))
                        .lineLimit(1)
                }
                if family != .systemSmall {
                    HStack(spacing: 26) {
                        Button(intent: PlayPauseIntent()) {
                            Image(systemName: info?.playing == true ? "pause.fill" : "play.fill")
                                .font(.system(size: 20, weight: .semibold))
                        }
                        .buttonStyle(.plain)
                        Button(intent: NextIntent()) {
                            Image(systemName: "forward.fill")
                                .font(.system(size: 16, weight: .semibold))
                        }
                        .buttonStyle(.plain)
                    }
                    .foregroundStyle(.white)
                }
            } else {
                emptyBadge
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(13)
        .shadow(color: .black.opacity(0.4), radius: 5, y: 1)
    }
}
