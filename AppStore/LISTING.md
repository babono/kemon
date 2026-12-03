# Mac App Store listing

Copy for App Store Connect, for the **Melodash App Store** target only. Everything here describes
that build: imported songs and the user's own `.lrc` lyrics, no Apple Music, no network.

Don't mention the direct download from melodash.app anywhere in this listing or the app. Pointing
store users to another way of getting the app is a common rejection reason.

Limits are App Store Connect's. Character counts include spaces.

---

## App information

| Field | Value |
|---|---|
| Name (30) | `Melodash: Singing Battle` (24) |
| Subtitle (30) | `Sing it. Feel it. Win it.` (25) |
| Bundle ID | `me.babonoo.kemon` |
| Primary category | Games (secondary: Music). Within Games, choose **Music** and **Family**. |
| Copyright | `© 2026 LumbazzZ Team` |
| Privacy Policy URL | `https://www.melodash.app/privacy` |
| Support URL | `https://www.melodash.app/support` |
| Marketing URL | leave blank |

## Promotional text (170)

> Gather 2–5 friends around one Mac and battle it out, song by song. Melodash scores your voice and
> your expression live, all on-device. Bring your own songs and lyrics!

## Description (4000)

> Melodash turns any Mac into a living-room singing battle.
>
> Two to five players take turns at the mic. While you sing, Melodash listens to your voice and
> watches your expression, then scores how well you feel the song, not just whether you hit the
> notes. After every turn you get a score; after the final round, a winner's podium.
>
> HOW IT SCORES
> • Voice: live pitch tracking rewards singing in tune, holding notes steady, coming in on time,
>   and using your dynamic range.
> • Expression: your Mac's camera reads your facial expression and compares it with the mood of
>   the song. Smile through an uplifting anthem; bring the feeling to a ballad.
> • Live feedback while you sing: a pitch needle, an energy meter, and synced lyrics.
>
> YOUR SONGS, YOUR LYRICS
> • Import your own audio files (MP3, M4A, WAV, AIFF).
> • Add synced lyrics with standard .lrc files. Pick them together with the song, or add them later.
> • A demo song, "When the Saints Go Marching In," is included so you can start a battle right away.
>
> THE BATTLE
> • 2–5 players and 1–5 rounds.
> • Pick an avatar and a name for each singer.
> • Mic Roulette decides who sings first.
> • Each singer picks their own song every round.
>
> PRIVATE BY DESIGN
> Everything happens on your Mac. Camera and microphone are analyzed live and never recorded,
> stored, or uploaded. Melodash has no network access, no accounts, and no tracking.
>
> Works best with a built-in or external camera and microphone. Headphones are not required.

## Keywords (100)

```
karaoke,sing,singing,party,game,battle,pitch,voice,lyrics,lrc,multiplayer,friends,music,contest
```
(95 characters. Don't repeat words already in the name or subtitle; Apple indexes those separately.)

## What's New (first release)

> First release on the Mac App Store.

---

## App Privacy ("nutrition label")

Choose **"No, we do not collect data from this app."** That's accurate for this build:

- Camera and microphone are processed in memory and never leave the Mac.
- The build has no network entitlement, so it can't send anything.
- No analytics, no crash reporting SDK, no accounts.

Result shown on the store: **Data Not Collected**.

## Age rating

Answer **None** to every content question. The demo song and the app's own content have no
mature themes. User-imported songs don't count toward the rating. Expected result: **4+**.

## Encryption

`ITSAppUsesNonExemptEncryption` is already `NO` in the build settings, so App Store Connect won't
ask about export compliance.

---

## App Review notes

Paste into **App Review Information → Notes**:

> Melodash is a local multiplayer singing game for 2–5 people sharing one Mac. It uses the camera
> (facial expression) and microphone (pitch) to score each performance.
>
> HOW TO TEST (about 2 minutes, no account needed)
> 1. Click PLAY. Keep 2 singers and 1 round, and click NEXT.
> 2. Pick an avatar and type a name for each player, then click START THE BATTLE.
> 3. Click SPIN for Mic Roulette, then START BATTLE.
> 4. Click Pick a Song and choose "When the Saints Go Marching In" (the bundled demo song, with
>    synced lyrics). It starts playing on its own.
> 5. Allow camera and microphone access when asked. Sing along, or hum or speak the lyrics: any
>    voice is scored. Click END EARLY at any time to skip to the score.
> 6. The score screen continues on its own (or click it). Repeat for player 2 to reach the
>    winner's podium.
>
> To test importing: click ADD SONG and choose an audio file together with a matching .lrc lyrics
> file (same file name). An imported song without lyrics shows a NO LYRICS tag; its lyrics button
> adds an .lrc later.
>
> PRIVACY
> All camera and microphone analysis runs on-device with Apple's Vision, Core ML, AVAudioEngine and
> Accelerate frameworks. Nothing is recorded, stored, or transmitted. The app has no network
> entitlement.
>
> CONTENT
> The bundled demo song is a public-domain traditional song in our own synthesized arrangement.
> The app ships no other music and fetches no lyrics; users supply their own songs and .lrc files.
>
> A demo video is attached.

**Sign-in required:** No. **Contact:** your name, phone and email (Apple only uses them if review
gets stuck).

> **Before submitting:** the button names above were checked against the code on 2026-12-03. If the
> UI changes, update these steps.

---

## Demo video (attach to the review notes)

1–2 minutes, screen recording with sound (QuickTime → New Screen Recording, with the microphone
on). No editing needed.

1. Launch the app: PLAY, 2 singers, 1 round, NEXT.
2. Pick avatars and names, START THE BATTLE, then SPIN for Mic Roulette and START BATTLE.
3. Player 1 picks the demo song. Show the camera and mic permission prompts being allowed.
4. Sing about 30 seconds: show the lyrics advancing, the pitch needle and the expression badge.
5. END EARLY → per-turn result.
6. Player 2 does a short turn → winner's podium.
7. ADD SONG: import an audio file with its `.lrc`, show it in Your Songs.

## Screenshots

Mac screenshots must be 16:10: **2880×1800** (or 1280×800, 1440×900, 2560×1600). 1–10 of them.
Use only the demo song or songs you have the rights to. Never show the copyrighted test songs.

1. Performance screen mid-song: lyrics, pitch needle, expression badge, camera preview.
2. Battle setup (players and rounds).
3. Avatar picking.
4. Mic Roulette turn order.
5. Per-turn result with the score breakdown.
6. Winner's podium.
7. Your Songs with an imported song and its lyrics button.

Tip: set the window to exactly 1440×900 points on a Retina display and capture with
Cmd-Shift-4, then Space, to get a 2880×1800 image.
