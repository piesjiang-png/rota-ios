//
//  LyricsScreen.swift
//  Rota for iOS — karaoke lyrics over the melted cover.
//

import SwiftUI

struct LyricsScreen: View {

    @EnvironmentObject var model: PlayerModel

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    Text(model.title)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(model.artist)
                        .font(.system(size: 12.5))
                        .foregroundStyle(.white.opacity(0.6))
                        .lineLimit(1)
                }
                Spacer()
                Button {
                    model.showLyrics = false
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white.opacity(0.85))
                        .frame(width: 32, height: 32)
                        .background(Circle().fill(.white.opacity(0.12)))
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 14)

            LyricsBody(lyrics: model.lyrics)
        }
    }
}

struct LyricsBody: View {

    @EnvironmentObject var model: PlayerModel
    @ObservedObject var lyrics: LyricsController

    var body: some View {
        switch lyrics.state {
        case .idle, .loading:
            status { ProgressView().tint(.white.opacity(0.7)); Text("Looking for lyrics…") }
        case .instrumental:
            status { Image(systemName: "music.note").font(.system(size: 30, weight: .light)); Text("Instrumental") }
        case .unavailable:
            status { Image(systemName: "quote.bubble").font(.system(size: 30, weight: .light)); Text("No lyrics for this song") }
        case .plain(let lines):
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                        if !line.isEmpty {
                            Text(line)
                                .font(.system(size: 22, weight: .bold))
                                .foregroundStyle(.white.opacity(0.85))
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
                .padding(26)
            }
        case .synced(let lines):
            SyncedLyrics(lines: lines)
        }
    }

    private func status<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(spacing: 12) { content() }
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(.white.opacity(0.6))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct SyncedLyrics: View {

    @EnvironmentObject var model: PlayerModel
    let lines: [LyricLine]

    private var activeIndex: Int? {
        let now = model.position + 0.35
        return lines.last(where: { $0.time <= now })?.id
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 30) {
                    Color.clear.frame(height: 40).id(-1)
                    ForEach(lines) { line in
                        let active = line.id == activeIndex
                        Button {
                            model.seek(to: line.time)
                        } label: {
                            Text(line.text)
                                .font(.system(size: 28, weight: .bold))
                                .foregroundStyle(.white.opacity(active ? 1 : 0.35))
                                .multilineTextAlignment(.leading)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .scaleEffect(active ? 1.0 : 0.97, anchor: .leading)
                        }
                        .buttonStyle(.plain)
                        .id(line.id)
                    }
                    Color.clear.frame(height: 160).id(Int.max)
                }
                .padding(.horizontal, 26)
                .animation(.spring(response: 0.45, dampingFraction: 0.9), value: activeIndex)
            }
            .onChange(of: activeIndex) { _, index in
                guard let index else { return }
                withAnimation(.spring(response: 0.55, dampingFraction: 0.92)) {
                    proxy.scrollTo(index, anchor: UnitPoint(x: 0, y: 0.32))
                }
            }
        }
        .mask(
            LinearGradient(
                stops: [
                    .init(color: .clear, location: 0),
                    .init(color: .black, location: 0.06),
                    .init(color: .black, location: 0.9),
                    .init(color: .clear, location: 1)
                ],
                startPoint: .top, endPoint: .bottom
            )
        )
    }
}
