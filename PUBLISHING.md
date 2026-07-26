# 📦 Publishing Rota to App Store Connect

> **Current plan (July 2026): macOS first — and only.** The iOS build is on
> hold (see README): iOS limits third-party control of the system music
> player, so shipping it now would mean shipping something flaky. Follow §0
> and §2 for the Mac App Store; §1 stays as reference for a future
> MusicKit-based iOS player.

The honest, complete path for shipping **Rota for macOS** and **Rota for iOS**
to the App Store. Written for this project's actual setup (ad-hoc dev builds,
SwiftPM on macOS, xcodegen on iOS) — follow top to bottom.

## 0. Prerequisites (once)

1. **Apple Developer Program** membership active (✅ you have it).
2. **Xcode installed** (✅) and signed in: *Xcode → Settings → Accounts → add
   your Apple ID* → select your team. Xcode manages certificates
   automatically from here — don't create them by hand.
3. In [App Store Connect](https://appstoreconnect.apple.com):
   *Apps → ＋ → New App*, one record per product:
   - **Rota** (macOS) — bundle id `io.github.aalemoro.rota`
   - **Rota** (iOS) — bundle id `io.github.aalemoro.rota-ios`
   Register the bundle ids in *Certificates, Identifiers & Profiles* first,
   each with the **App Groups** capability (`group.io.github.aalemoro.rota`).
4. **Privacy policy URL** (required): https://aalemoro.github.io/Rota/privacy.html

## 1. Rota for iOS (the straightforward one)

```bash
xcodegen generate && open Rota.xcodeproj
```

1. Both targets → *Signing & Capabilities* → select your **Team**
   (automatic signing). Verify the App Group is ticked on both.
2. Test on your iPhone until happy.
3. *Product → Archive* → *Distribute App → App Store Connect → Upload*.
4. In App Store Connect: fill metadata (see §3), add 6.7" + 6.1" screenshots
   (run on device / simulator, ⌘S), pick the build, **Submit for Review**.

App Review notes to include: *"Controls the user's own Apple Music playback
via MediaPlayer. Lyrics fetched from lrclib.net (metadata only). No account,
no ads, no tracking."*

## 2. Rota for macOS (two decisions first)

**Decision A — which variant ships to the Mac App Store?**
MAS requires the **App Sandbox**. Automating Apple Music from a sandboxed app
is allowed with the scripting-targets entitlement, but automating **Spotify**
needs a temporary Apple Events exception that reviewers routinely reject.
→ Recommended: ship the **Apple Music-only build (main branch)** to MAS, and
keep the Spotify-enabled build as the free "direct" download (site + Homebrew).
This is exactly how established players handle it.

**Decision B — entitlements.** Create `scripts/mas.entitlements`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>com.apple.security.app-sandbox</key><true/>
	<key>com.apple.security.network.client</key><true/>
	<key>com.apple.security.automation.apple-events</key><true/>
	<key>com.apple.security.scripting-targets</key>
	<dict>
		<key>com.apple.Music</key>
		<array><string>com.apple.Music.playback</string><string>com.apple.Music.library.read</string></array>
	</dict>
	<key>com.apple.security.application-groups</key>
	<array><string>group.io.github.aalemoro.rota</string></array>
</dict>
</plist>
```

Then sign with your Apple Distribution identity instead of ad-hoc
(`security find-identity -v -p codesigning` to list):

```bash
make app
codesign --force --options runtime \
  --entitlements scripts/mas.entitlements \
  --sign "Apple Distribution: <your name> (<TEAMID>)" \
  build/Rota.app/Contents/PlugIns/RotaWidgetExtension.appex
codesign --force --options runtime \
  --entitlements scripts/mas.entitlements \
  --sign "Apple Distribution: <your name> (<TEAMID>)" build/Rota.app
productbuild --component build/Rota.app /Applications \
  --sign "3rd Party Mac Developer Installer: <your name> (<TEAMID>)" build/Rota.pkg
xcrun altool --upload-app -f build/Rota.pkg -t macos ...   # or use Transporter.app (easier)
```

Test the sandboxed build thoroughly first — the Apple Events permission
prompt and the app-group container both behave slightly differently under
the sandbox. Reviewers will ask why you need Apple Events: the usage string
already explains it; repeat it in the review notes.

**Interim option (zero review risk):** notarized Developer ID distribution —
`codesign --options runtime` with your *Developer ID Application* identity,
`xcrun notarytool submit`, staple, and the site/Homebrew download loses the
right-click-to-open dance. Worth doing regardless of MAS.

## 3. Shared App Store metadata (copy-paste starting point)

- **Name:** Rota — Now Playing Widget
- **Subtitle:** Apple Music, artwork first
- **Keywords:** music,widget,now playing,lyrics,apple music,album art,player
- **Description:** open with the README's first two paragraphs; keep the
  feature bullets; close with the privacy paragraph.
- **Category:** Music
- **Privacy — Data Collection:** *Data Not Collected* (nothing leaves the
  device except title/artist/album/duration to lrclib.net and Apple's
  iTunes Search API over HTTPS, neither tied to identity — declare
  "no data collected" and explain the lookups in review notes).

## 4. Suggested order

1. Notarize the macOS direct download (30 min, immediate win).
2. Ship **iOS** to TestFlight → App Store (simplest review).
3. Ship **macOS (Apple Music-only)** to MAS.
4. Keep Spotify builds on the site/Homebrew channel.
