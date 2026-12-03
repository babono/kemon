# Melodash

Melodash is a local, couch-multiplayer **singing battle** that scores **how you feel a song, not
just whether you hit the notes**. 2–5 players take turns singing; as each player performs, the app
listens to their voice *and* watches their expression, gives live feedback, and hands back a
per-turn score. A space-themed wizard runs the whole battle — setup, avatars, a "Mic Roulette"
turn order, per-turn results, and a final podium.

Everything runs **on-device** with Apple frameworks only — **Vision + Core ML** for expression,
**AVAudioEngine + Accelerate** for voice, **MusicKit** for Apple Music. Ships for **macOS** in two
builds: the full app direct from [melodash.app](https://www.melodash.app/), and a reduced Mac App
Store build (see [Distribution](#distribution)).

> **Deep dive:** [`TECH_REPORT.md`](TECH_REPORT.md) has the full system architecture, the scoring
> formulas, the audio-session choreography, and the design decisions (with diagrams).

## How it scores

Each performance blends **two independent signals**, computed live and entirely on-device:

- **Voice** — realtime pitch (FFT autocorrelation via Accelerate), scored on a *relative* model:
  in-tune-ness to the nearest note, pitch stability, onset timing vs. the lyric lines, and dynamic
  range. No reference melody needed.
- **Expression** — facial emotion (a Core ML classifier + a Vision-landmark smile score) compared
  against the target *"vibe"* of the song's genre via cosine similarity.

`overall = 0.4 · expression + 0.6 · voice`, and it **degrades gracefully** — no camera scores on
voice alone, no mic scores on expression alone. Live during the song: a pitch needle (note +
cents), an energy meter, lyric highlighting synced to the audio, and an emotion badge.

## Song sources

Every song plays through one seam (`PlaybackSource`) so the rest of the app is identical:

| Source | Playback | Vocal-suppress | Lyrics |
|---|---|---|---|
| **Bundled** (`.m4a` in the app) | `AVAudioEngine` | ✅ center-channel | bundled `.lrc` |
| **Imported** (user's own file) | `AVAudioEngine` | ✅ center-channel | user's own `.lrc` |
| **Apple Music** (MusicKit) | `ApplicationMusicPlayer` | ❌ (DRM — no sample access) | fetched at runtime |

Imported songs get lyrics from an `.lrc` the user supplies: picked together with the audio in
**Add Song** (paired by file name), or attached later from the lyrics button on the song's row. An
`.lrc` sitting next to the audio is also picked up automatically in the direct build, which can read
it without the sandbox. The file is parsed once and stored on the `Song`.

For local songs the backing track and the mic share one `AVAudioEngine`, so voice-processing
**echo cancellation** keeps the captured voice clean on speaker. Apple Music plays the full mix
(no vocal dimming is possible on DRM audio) — **headphones recommended** so the mic hears only you.

## Architecture

SwiftUI + SwiftData. Two roots — a `BattleController` (the game state machine) and a
`MelodashEngine` (the per-turn scoring coordinator that drives lyric sync, scoring, and progress
off a **single audio clock**). Protocol seams keep the hardware/ML boundaries swappable:

- **`PlaybackSource`** — `LocalAudioEngine` (local files) vs. `MusicKitPlaybackSource` (Apple Music)
- **`VocalSuppressing`** — the vocal-dim capability, split out so only local sources conform
- **`VocalSeparating`** — `CenterChannelSuppressor` today; an on-device stem separator could drop in later
- **`EmotionAnalyzing`** — the Core ML classifier, with a geometry-based placeholder fallback

```
Melodash/
├─ App/           MelodashApp (@main, ModelContainer), ContentView (screen router)
├─ Models/        Song (+ genres), Emotion, VoiceReading, Player/Avatar, BattleTurn, SampleData, SongImporter
├─ Engine/        MelodashEngine, PlaybackSource + LocalAudioEngine + MusicKitPlaybackSource + VoiceSuppressor,
│                 MicController + PitchDetector, CameraController + EmotionAnalyzing + EmotionFusion,
│                 ScoringMatrix + VoiceScoringMatrix, LyricsLoader + LyricsService
├─ Flow/          BattleController + the battle screens (Home, Setup, AvatarPick, TurnOrder,
│                 RoundIntro, SongPick, Performance, Result, Winners, Lobby) + AppleMusicSearcher
├─ DesignSystem/  Tokens, Theme, SpaceScene, SharedComponents, CameraPreview
└─ Resources/     Info.plist, fonts (Orbitron, Poppins); Assets and the optional
                  MelodashEmotionClassifier.mlmodel live alongside
```

## Requirements

- **Xcode 26+**.
- Targets **macOS 15+**.
- Because the app uses the **camera and microphone**, run it on a real **Mac**.

The project is macOS-only (`SUPPORTED_PLATFORMS = macosx`). The `#if os(iOS)` branches are still in
the source, so restoring an iOS build is one build-setting change — but Sparkle (see
[Distribution](#distribution)) is macOS-only and would have to be excluded.

## Build & run

```sh
open Melodash.xcodeproj
```

Select the **Melodash** scheme and run on My Mac. On first launch the app
seeds a small bundled catalog; grant **camera** and **microphone** permission when prompted.

## The emotion model

The expression classifier is a Create ML image classifier bundled as
`Melodash/MelodashEmotionClassifier.mlmodel` (Xcode compiles it to `.mlmodelc`). It's loaded by
name at runtime; **if it's ever absent, the app falls back to a geometry-based placeholder** so the
whole pipeline still runs. Retraining is a drop-in replacement of that file.

## Apple Music setup

Apple Music playback needs one-time setup:

1. Enable **MusicKit** for the app's App ID in the [Apple Developer portal](https://developer.apple.com/account)
   → Identifiers → *(your bundle ID)* → **MusicKit** → Save. The App ID must match the project's
   bundle identifier exactly.
2. Run signed into an **active Apple Music subscription** (non-subscribers get 30-second previews).

Then use **Search** / the **＋** in the song list to add an Apple Music track. MusicKit works via
the App ID service plus the `NSAppleMusicUsageDescription` string (already set) — no entitlements
file needed.

> **Note on the bundle identifier:** the product is branded *Melodash*, but the bundle id is kept
> as `me.babonoo.kemon` because that is the App ID registered for MusicKit. Changing it requires
> registering a new App ID with MusicKit enabled.

## Distribution

Melodash ships as **two builds of one codebase**, as two targets in the project:

| | **Melodash** (direct) | **Melodash App Store** |
|---|---|---|
| Channel | DMG from [melodash.app](https://www.melodash.app/) | Mac App Store |
| Songs | Bundled, imported, Apple Music | Imported only |
| Lyrics | Bundled `.lrc`, user `.lrc`, fetched for Apple Music | User `.lrc` only |
| Updates | Sparkle | The store |
| Sandbox | No (hardened runtime) | Yes |
| Entitlements / Info.plist | `Melodash/Melodash.entitlements`, `Melodash/Resources/Info.plist` | `AppStore/Melodash.entitlements`, `AppStore/Info.plist` |

The App Store target compiles with `APP_STORE` set, which removes Sparkle, the Apple Music UI and
playback, and network lyrics. It also excludes `LyricsService.swift`, the MusicKit files, and the
bundled songs and `.lrc` files from the target entirely, so none of them are in the binary. Both
use the bundle ID `me.babonoo.kemon`.

### Direct build

```sh
scripts/release.sh            # archive → Developer ID → notarize → staple → DMG → appcast
scripts/release.sh --dmg-only # resume from an already-notarized app
```

`release.sh` refuses to emit a build that `spctl` rejects. That guard exists because the first
public build was signed but **never notarized** — hardened runtime was off, which notarization
requires — so Gatekeeper blocked it for every user but the developer.

Updates go through **Sparkle**. The app checks `https://www.melodash.app/appcast.xml`, and each
release is signed with an EdDSA key whose private half lives in the developer's login keychain.
**That key is unrecoverable:** lose it and every installed copy becomes permanently un-updatable.

The DMG install window is styled by `scripts/build-dmg.sh`, which drives Finder over AppleScript —
so packaging needs a GUI login session and a one-time Automation permission. The background art is
generated by `scripts/make-dmg-background.swift` and committed under `scripts/dmg-assets/`.

### Verifying a release

Signing, notarization and Gatekeeper all pass happily on a binary that cannot resolve its own
frameworks — an early build shipped crashing at launch on a bad `@rpath` and cleared every one of
those checks. **Always install from the DMG to `/Applications` and launch it** before publishing.

### App Store build

```sh
scripts/release-appstore.sh           # archive → verify → export a .pkg for Transporter
scripts/release-appstore.sh --upload  # archive → verify → upload to App Store Connect
```

Before exporting, the script refuses an archive that contains Sparkle, the appcast keys, the lyric
providers' hosts, or bundled songs, or that lacks the App Sandbox entitlement. Any one of those
would get the build rejected, and each comes from the direct target leaking into this one.

Why the store build is reduced:

1. **Lyrics.** `Engine/LyricsService.swift` fetches synced lyrics from LRCLIB and an aggregator
   scraping Genius/Musixmatch/NetEase. LRCLIB's code is open source, but the lyrics belong to their
   publishers, so serving them is unlicensed distribution (**guideline 5.2**). The store build only
   shows lyrics the user supplies.
2. **Apple Music terms.** Using catalog playback as karaoke backing while scoring the singer
   stretches the Apple Music API's restrictions on derivative and manipulated use.
3. **Bundled songs** are unlicensed development material (see [Content & licensing](#content--licensing)).
4. **Updates.** Third-party updaters are not allowed (guideline 2.4.5), so Sparkle is out.

Still to do before submitting:

- **Reviewability.** The store build ships one song, the demo below, so a reviewer can play a
  battle straight away. Add review notes and a demo video too. Without them, a reviewer who can't
  play a singing game is likely to answer "unable to review."
- **Face data** draws reviewer attention. Vision runs on-device and nothing is transmitted (the
  store build has no network entitlement at all); the privacy nutrition labels and review notes
  should say so.
- **Sound effects and BGM** (`Resources/*.mp3`) ship in both builds. They are royalty-free.

A sandboxed app keeps its data in `~/Library/Containers/me.babonoo.kemon`, so someone moving from
the DMG to the store build starts with an empty library.

**Do not delete the App Store Connect record.** An unsubmitted record costs nothing, and deleting
one **permanently burns its bundle ID** — `me.babonoo.kemon` could never back another record. A
different bundle ID means macOS treats it as a different app, so existing direct-download users
would not upgrade into it. Direct distribution never touches App Store Connect: Developer ID
signing and notarization are separate systems, and the only thing used here is an app-specific
password tied to the Apple ID, not to any app record.

Licensing lyrics (Musixmatch and LyricFind have commercial APIs) would let the store build show
lyrics for any song, and would remove the legal risk the direct build still carries.

## Content & licensing

**The demo song, "When the Saints Go Marching In"** (`Resources/WhenTheSaints.m4a` + `.lrc`), is the
only song cleared for release, and the only one in the App Store build. The tune and lyrics are a
traditional spiritual in the public domain, and the recording is ours:
`scripts/make-demo-song.swift` synthesizes every instrument from scratch (no samples or sound banks)
and writes the `.lrc` from the same note data, so the lyrics stay in sync. To regenerate it, follow
the usage block at the top of that script.

**Player avatars** (`avatar-1` … `avatar-12`) are drawn by `scripts/make-avatars.swift` in Core
Graphics, so they're ours. They replaced Apple Memoji images, which are Apple's artwork and can't
ship as an app's own avatars. Rerun the script to change them; keep the names in `Avatar.catalog`
(`Models/Player.swift`) in the same order.

The other songs bundled in the repo are for **development and internal testing only** and are not licensed
for distribution. Shipping a public build with recognizable songs requires the full music-licensing
stack (mechanical + sync + master + performance + lyric-display rights). For a wider beta, swap to
royalty-free/owned content. Apple Music lyrics are fetched at runtime from public providers (LRCLIB
primary, with a fallback aggregator), disambiguated by track duration, since MusicKit exposes no
lyrics API.

## Privacy

Camera and microphone are processed **entirely on-device** and never uploaded or recorded. The only
data leaving the device is a song's title/artist/duration, sent to fetch public synced lyrics. The
app doesn't track users. The direct build runs **unsandboxed under the hardened runtime**, holding
only the two entitlements the runtime still gates — camera and microphone. The App Store build runs
in the **App Sandbox** with camera, microphone and user-selected read-only files, and **no network
access**: nothing leaves the Mac. See [`PrivacyInfo.xcprivacy`](Melodash/PrivacyInfo.xcprivacy).

## Status

Scoring engine, Apple Music search, and remote lyrics are implemented and building on macOS.
On-device validation of the end-to-end singing experience (pitch accuracy, echo cancellation,
MusicKit playback, multi-turn battles) is the ongoing pre-release checklist.
```
