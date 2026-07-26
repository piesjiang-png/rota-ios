//
//  PlayerScreen.swift
//  Rota for iOS — artwork card, title, seek bar, transport controls.
//

import SwiftUI
import MediaPlayer

struct PlayerScreen: View {

    @EnvironmentObject var model: PlayerModel

    var body: some View {
        VStack(spacing: 26) {
            Spacer(minLength: 10)

            artworkCard
                .padding(.horizontal, 34)

            VStack(alignment: .leading, spacing: 4) {
                Text(model.title.isEmpty ? "Nothing playing" : model.title)
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.system(size: 16))
                    .foregroundStyle(.white.opacity(0.6))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 34)

            SeekBarIOS()
                .padding(.horizontal, 34)

            controls

            VolumeSlider()
                .frame(height: 34)
                .padding(.horizontal, 44)

            Spacer(minLength: 8)

            Button {
                model.showLyrics = true
            } label: {
                Label("Lyrics", systemImage: "quote.bubble")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .padding(.horizontal, 18)
                    .padding(.vertical, 9)
                    .background(Capsule().fill(.white.opacity(0.12)))
            }
            .padding(.bottom, 18)
        }
    }

    private var subtitle: String {
        if model.artist.isEmpty { return model.album }
        if model.album.isEmpty { return model.artist }
        return "\(model.artist) — \(model.album)"
    }

    private var artworkCard: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(Color.white.opacity(0.06))
            if let artwork = model.artwork {
                Image(uiImage: artwork)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: "music.note")
                    .font(.system(size: 44, weight: .light))
                    .foregroundStyle(.white.opacity(0.4))
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .shadow(color: .black.opacity(0.45), radius: 26, y: 14)
        .scaleEffect(model.isPlaying ? 1.0 : 0.94)
        .animation(.spring(response: 0.45, dampingFraction: 0.8), value: model.isPlaying)
    }

    private var controls: some View {
        HStack(spacing: 52) {
            Button { model.previous() } label: {
                Image(systemName: "backward.fill")
                    .font(.system(size: 30, weight: .semibold))
            }
            Button { model.togglePlayPause() } label: {
                Image(systemName: model.isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: 44, weight: .semibold))
                    .frame(width: 60)
            }
            Button { model.next() } label: {
                Image(systemName: "forward.fill")
                    .font(.system(size: 30, weight: .semibold))
            }
        }
        .foregroundStyle(.white)
    }
}

// MARK: - Seek bar

struct SeekBarIOS: View {

    @EnvironmentObject var model: PlayerModel
    @State private var dragging = false

    private var position: Double {
        model.isScrubbing ? model.scrubPosition : model.position
    }

    var body: some View {
        VStack(spacing: 6) {
            GeometryReader { geo in
                let width = geo.size.width
                let progress = model.duration > 0 ? max(0, min(1, position / model.duration)) : 0
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.25)).frame(height: dragging ? 8 : 5)
                    Capsule().fill(.white.opacity(0.95))
                        .frame(width: max(5, width * progress), height: dragging ? 8 : 5)
                }
                .frame(width: width, height: geo.size.height)
                .contentShape(Rectangle())
                .animation(.easeOut(duration: 0.15), value: dragging)
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            guard model.duration > 0 else { return }
                            dragging = true
                            model.isScrubbing = true
                            model.scrubPosition = max(0, min(1, value.location.x / width)) * model.duration
                        }
                        .onEnded { value in
                            guard model.duration > 0 else { return }
                            model.seek(to: max(0, min(1, value.location.x / width)) * model.duration)
                            dragging = false
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                model.isScrubbing = false
                            }
                        }
                )
            }
            .frame(height: 22)

            HStack {
                Text(format(position))
                Spacer()
                Text(model.duration > 0 ? "−" + format(max(0, model.duration - position)) : "")
            }
            .font(.system(size: 12, weight: .medium).monospacedDigit())
            .foregroundStyle(.white.opacity(0.55))
        }
    }

    private func format(_ seconds: Double) -> String {
        guard seconds.isFinite, seconds >= 0 else { return "0:00" }
        let total = Int(seconds.rounded())
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

// MARK: - System volume (the only sanctioned way on iOS)

struct VolumeSlider: UIViewRepresentable {
    func makeUIView(context: Context) -> MPVolumeView {
        let view = MPVolumeView(frame: .zero)
        view.tintColor = .white
        return view
    }
    func updateUIView(_ uiView: MPVolumeView, context: Context) {}
}
