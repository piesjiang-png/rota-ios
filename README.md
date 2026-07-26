<p align="center">
  <img src="design/AppIcon-1024.png" width="110" style="border-radius:24px" alt="Rota icon" />
</p>

<h1 align="center">Rota for iOS</h1>

<p align="center">
  The companion to <a href="https://github.com/aalemoro/Rota">Rota for macOS</a>:<br/>
  Apple Music on your home screen — artwork-first, with synced lyrics.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/iOS-17%2B-blue?logo=apple" alt="iOS 17+" />
  <img src="https://img.shields.io/badge/Swift-5.9-orange?logo=swift" alt="Swift 5.9" />
  <img src="https://img.shields.io/badge/status-on%20hold-orange" alt="On hold" />
  <img src="https://img.shields.io/badge/license-MIT-lightgrey" alt="MIT" />
</p>

---

## ✨ What it does

- 🎵 Mirrors and controls the **system Apple Music player** (`MPMusicPlayerController.systemMusicPlayer`) — play/pause, skip, seek. No sign-in.
- 🎨 **Artwork-first** full-screen player in Rota's design language: the cover melts into the background, baked with CoreImage. Missing covers resolve from Apple's catalogue automatically.
- 🎤 **Synced lyrics** via [LRCLIB](https://lrclib.net) with karaoke highlighting and tap-to-seek — the exact engine from Rota for macOS.
- 🧩 **Home screen widgets** (small & medium) with working play/pause and skip buttons via interactive App Intents.

## 🛠 Build & run

Requires **Xcode 16+** and [xcodegen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`):

```bash
# 1. Get the code
git clone https://github.com/aalemoro/Rota-iOS.git
cd Rota-iOS

# 2. Generate the Xcode project from project.yml
xcodegen generate

# 3. Open it, pick your team in Signing & Capabilities, and Run on
#    your iPhone (the simulator has no Apple Music playback)
open Rota.xcodeproj
```

First launch on device: allow **Media & Apple Music** access when asked, then play something in the Music app.

> ⚠️ **Status: experimental — on hold.** iOS puts hard limits on
> controlling the system Apple Music player from third-party apps:
> `MPMusicPlayerController` reports unreliable metadata/artwork for
> streaming content and background mirroring is restricted. After on-device
> testing we decided the polished Rota experience lives on
> **[macOS](https://github.com/aalemoro/Rota)** — that app is fully tested
> and shipping. A proper iOS version would be a MusicKit *player* (its own
> queue and playback) rather than a remote for the Music app — a different
> product, planned as a separate effort. This repo stays public as the
> working scaffold for it (the widget pipeline and Springboard screenshot
> automation are solid and reusable).

## 🟢 Spotify on iOS?

On iOS there is no AppleScript: controlling Spotify requires the official
[Spotify iOS SDK](https://developer.spotify.com/documentation/ios) (App Remote +
OAuth with a client ID from the Spotify developer dashboard). It's on the
roadmap as an opt-in module — the macOS app already supports Spotify on the
[`spotify` branch](https://github.com/aalemoro/Rota/tree/spotify).

## 📦 App Store

See [PUBLISHING.md](PUBLISHING.md) for the full App Store Connect path
(both this app and Rota for macOS).

## 📄 License

[MIT](LICENSE) © 2026 Alessandro Gaudio. Lyrics data courtesy of LRCLIB.
