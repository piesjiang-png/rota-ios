//
//  RootView.swift
//  Rota for iOS — the full-screen player, in Rota's macOS design language.
//

import SwiftUI

struct RootView: View {

    @EnvironmentObject var model: PlayerModel

    var body: some View {
        ZStack {
            Background(artwork: model.artwork,
                       blurred: model.artworkBlurred,
                       dimmed: model.showLyrics)
                .ignoresSafeArea()

            switch model.availability {
            case .unknown:
                ProgressView().tint(.white)
            case .denied:
                PermissionView()
            case .ready:
                if model.showLyrics {
                    LyricsScreen()
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                } else {
                    PlayerScreen()
                        .transition(.opacity)
                }
            }
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: model.showLyrics)
    }
}

// MARK: - Background

struct Background: View {

    let artwork: UIImage?
    let blurred: UIImage?
    var dimmed: Bool

    var body: some View {
        GeometryReader { geo in
            ZStack {
                if let artwork {
                    if dimmed {
                        Image(uiImage: blurred ?? artwork)
                            .resizable()
                            .scaledToFill()
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                            .overlay(Color.black.opacity(0.45))
                    } else {
                        Image(uiImage: blurred ?? artwork)
                            .resizable()
                            .scaledToFill()
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                            .overlay(Color.black.opacity(0.35))
                    }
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
    }
}

// MARK: - Permission

struct PermissionView: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "lock.shield")
                .font(.system(size: 40, weight: .light))
                .foregroundStyle(.white.opacity(0.5))
            Text("Permission needed")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(.white)
            Text("Allow Rota to access Apple Music in\nSettings → Rota → Media & Apple Music.")
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.55))
                .multilineTextAlignment(.center)
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .background(Capsule().fill(.white.opacity(0.15)))
            .padding(.top, 10)
        }
        .padding(30)
    }
}
