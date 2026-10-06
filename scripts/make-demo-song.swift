#!/usr/bin/env swift
//
// make-demo-song.swift — renders Melodash's bundled demo song, "When the Saints
// Go Marching In", and its synced lyrics.
//
// Why it exists: the App Store build ships no unlicensed music, and a reviewer
// needs at least one song with lyrics to play a battle. This song is a
// traditional spiritual in the public domain (tune and lyrics). Famous
// recordings of it are still copyrighted, so this script makes our own: every
// instrument is synthesized here from sine waves and noise. No samples, sound
// banks or loops are used, so the audio is wholly ours.
//
// The lyrics' timestamps come from the same note data that drives the audio,
// so the two can't drift apart.
//
// Usage (from the repo root):
//   swiftc -O scripts/make-demo-song.swift -o /tmp/make-demo-song
//   /tmp/make-demo-song /tmp/WhenTheSaints.wav Melodash/Resources/WhenTheSaints.lrc
//   afconvert -f m4af -d aac -b 192000 /tmp/WhenTheSaints.wav Melodash/Resources/WhenTheSaints.m4a
//
// Dixieland "two-beat" arrangement in F at 112 bpm: tuba on beats 1 and 3,
// piano chords on 2 and 4, swung hi-hat, and a trumpet playing the tune as a
// guide melody. Four-bar intro, four verses, a final hit.
//

import Foundation

// MARK: - Timing

let sampleRate = 44_100.0
let bpm = 112.0
let secondsPerBeat = 60.0 / bpm
/// The tune is written in C below; this moves it to F, which puts the melody
/// at F4–C5: comfortable for most voices, or an octave down.
let transpose = 5

let introBeats = 16.0
let verseBeats = 64.0
let verseCount = 4

func verseStart(_ verse: Int) -> Double { introBeats + Double(verse) * verseBeats }

// MARK: - The tune (in C; beat 0 = first downbeat of a verse)

struct Note { let beat: Double; let pitch: Int; let length: Double }

/// One verse of melody. The first three notes ("Oh when the") are the pickup
/// into the verse, so they sit before beat 0.
let melody: [Note] = [
    // Oh when the saints / go march-ing in
    Note(beat: -3, pitch: 60, length: 1), Note(beat: -2, pitch: 64, length: 1),
    Note(beat: -1, pitch: 65, length: 1), Note(beat: 0, pitch: 67, length: 4),
    Note(beat: 5, pitch: 60, length: 1), Note(beat: 6, pitch: 64, length: 1),
    Note(beat: 7, pitch: 65, length: 1), Note(beat: 8, pitch: 67, length: 4),
    // Oh when the saints go march-ing in
    Note(beat: 13, pitch: 60, length: 1), Note(beat: 14, pitch: 64, length: 1),
    Note(beat: 15, pitch: 65, length: 1), Note(beat: 16, pitch: 67, length: 2),
    Note(beat: 18, pitch: 64, length: 2), Note(beat: 20, pitch: 60, length: 2),
    Note(beat: 22, pitch: 64, length: 2), Note(beat: 24, pitch: 62, length: 4),
    // Oh Lord I want to be in that num-ber
    Note(beat: 29, pitch: 64, length: 1), Note(beat: 30, pitch: 64, length: 1),
    Note(beat: 31, pitch: 62, length: 1), Note(beat: 32, pitch: 60, length: 3),
    Note(beat: 35, pitch: 60, length: 1), Note(beat: 36, pitch: 64, length: 2),
    Note(beat: 38, pitch: 67, length: 1), Note(beat: 39, pitch: 67, length: 1),
    Note(beat: 40, pitch: 65, length: 4),
    // When the saints go march-ing in
    Note(beat: 46, pitch: 64, length: 1), Note(beat: 47, pitch: 65, length: 1),
    Note(beat: 48, pitch: 67, length: 2), Note(beat: 50, pitch: 64, length: 2),
    Note(beat: 52, pitch: 60, length: 2), Note(beat: 54, pitch: 62, length: 2),
    Note(beat: 56, pitch: 60, length: 4),
]

struct Chord { let tones: [Int]; let root: Int; let fifth: Int }

let C  = Chord(tones: [60, 64, 67], root: 36, fifth: 43)
let C7 = Chord(tones: [58, 60, 64, 67], root: 36, fifth: 43)
let F  = Chord(tones: [60, 65, 69], root: 41, fifth: 36)
let Fm = Chord(tones: [60, 65, 68], root: 41, fifth: 36)
let G7 = Chord(tones: [59, 62, 65, 67], root: 43, fifth: 38)

/// Chords for each half-bar (beats 1–2, 3–4) of the 16-bar verse.
let verseHarmony: [Chord] = [
    C, C,   C, C,   C, C,   C, C,   C, C,   C, C,   G7, G7, G7, G7,
    C, C,   C7, C7, F, F,   F, Fm,  C, C,   G7, G7, C, C,   C, G7,
]
let introHarmony: [Chord] = [C, C, C, C, G7, G7, C, G7]

/// Public-domain verses. Each verse is four lines; the beats are where each
/// line's first sung note falls, relative to the verse.
let verseLyrics: [[String]] = [
    ["Oh when the saints go marching in", "Oh when the saints go marching in",
     "Oh Lord, I want to be in that number", "When the saints go marching in"],
    ["Oh when the sun refuse to shine", "Oh when the sun refuse to shine",
     "Oh Lord, I want to be in that number", "When the sun refuse to shine"],
    ["Oh when the trumpet sounds its call", "Oh when the trumpet sounds its call",
     "Oh Lord, I want to be in that number", "When the trumpet sounds its call"],
    ["Oh when the saints go marching in", "Oh when the saints go marching in",
     "Oh Lord, I want to be in that number", "When the saints go marching in"],
]
let lineStartBeats: [Double] = [-3, 13, 29, 46]

// MARK: - Mix buffer

let finalHitBeat = verseStart(verseCount - 1) + 60
let totalSeconds = (finalHitBeat + 4) * secondsPerBeat + 3.5
let frameCount = Int(totalSeconds * sampleRate)
var left = [Float](repeating: 0, count: frameCount)
var right = [Float](repeating: 0, count: frameCount)

/// Mixes a mono sound into the stereo buffer with constant-power panning
/// (`pan` −1 left … +1 right).
func place(_ sound: [Float], atBeat beat: Double, gain: Float, pan: Float) {
    let start = Int(beat * secondsPerBeat * sampleRate)
    let angle = Double(pan + 1) * .pi / 4
    let gl = gain * Float(cos(angle)), gr = gain * Float(sin(angle))
    for (i, s) in sound.enumerated() {
        let j = start + i
        guard j >= 0, j < frameCount else { continue }
        left[j] += s * gl
        right[j] += s * gr
    }
}

func frequency(_ midi: Double) -> Double { 440 * pow(2, (midi - 69) / 12) }

/// A seeded generator, so every render is byte-identical.
struct Noise {
    var state: UInt64 = 0x5EED_5A1E
    mutating func next() -> Float {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Float((state >> 40) & 0xFF_FFFF) / Float(0x80_0000) - 1
    }
}
var noise = Noise()

// MARK: - Instruments

/// Piano-ish: decaying harmonics, the upper ones dying faster, with a touch of
/// string inharmonicity.
func piano(_ midi: Int, seconds held: Double) -> [Float] {
    let f = frequency(Double(midi))
    let n = Int((held + 0.5) * sampleRate)
    var out = [Float](repeating: 0, count: n)
    for i in 0..<n {
        let t = Double(i) / sampleRate
        var s = 0.0
        for h in 1...7 {
            let hd = Double(h)
            s += sin(2 * .pi * f * hd * (1 + 0.0003 * hd * hd) * t)
                * exp(-t * (1.2 + 1.4 * hd)) / pow(hd, 1.5)
        }
        let attack = min(1, t / 0.004)
        let release = t > held ? exp(-(t - held) * 14) : 1
        out[i] = Float(s * attack * release)
    }
    return out
}

/// Tuba-ish: a warm, mostly low-harmonic tone with a little brightness on the
/// attack.
func tuba(_ midi: Int, seconds held: Double) -> [Float] {
    let f = frequency(Double(midi))
    let amps: [Double] = [1, 0.62, 0.38, 0.22, 0.12, 0.06]
    let n = Int((held + 0.15) * sampleRate)
    var out = [Float](repeating: 0, count: n)
    for i in 0..<n {
        let t = Double(i) / sampleRate
        let bite = 1 + 0.9 * exp(-t * 18)
        var s = 0.0
        for (k, a) in amps.enumerated() {
            let h = Double(k + 1)
            s += sin(2 * .pi * f * h * t) * a * (k >= 2 ? bite : 1)
        }
        let attack = min(1, t / 0.025)
        let body = exp(-t * 0.9)
        let release = t > held ? exp(-(t - held) * 30) : 1
        out[i] = Float(s * attack * body * release)
    }
    return out
}

/// Trumpet-ish: a bright, buzzy additive tone that opens up after the attack,
/// with delayed vibrato.
func trumpet(_ midi: Int, seconds held: Double) -> [Float] {
    let f = frequency(Double(midi))
    let n = Int((held + 0.12) * sampleRate)
    var out = [Float](repeating: 0, count: n)
    var phase = 0.0
    for i in 0..<n {
        let t = Double(i) / sampleRate
        let vibratoDepth = 0.0045 * min(1, max(0, (t - 0.22) / 0.25))
        let inst = f * (1 + vibratoDepth * sin(2 * .pi * 5.4 * t))
        phase += 2 * .pi * inst / sampleRate
        // Brightness: the harmonic roll-off eases as the note speaks.
        let rolloff = 0.42 - 0.24 * min(1, t / 0.07)
        var s = 0.0
        for h in 1...14 {
            let hd = Double(h)
            s += sin(phase * hd) * exp(-(hd - 1) * rolloff) / hd
        }
        let attack = min(1, t / 0.035)
        let release = t > held ? exp(-(t - held) * 40) : 1
        out[i] = Float(s * attack * release * 0.8)
    }
    return out
}

func kick() -> [Float] {
    let n = Int(0.4 * sampleRate)
    var out = [Float](repeating: 0, count: n)
    var phase = 0.0
    for i in 0..<n {
        let t = Double(i) / sampleRate
        phase += 2 * .pi * (48 + 75 * exp(-t * 28)) / sampleRate
        out[i] = Float(sin(phase) * exp(-t * 8))
    }
    return out
}

/// A soft, brushy snare: filtered noise over a short body tone.
func snare() -> [Float] {
    let n = Int(0.3 * sampleRate)
    var out = [Float](repeating: 0, count: n)
    var lowpassed: Float = 0
    for i in 0..<n {
        let t = Double(i) / sampleRate
        lowpassed += 0.35 * (noise.next() - lowpassed)
        let body = Float(sin(2 * .pi * 185 * t) * exp(-t * 30)) * 0.4
        out[i] = lowpassed * Float(exp(-t * 16)) * 1.4 + body
    }
    return out
}

/// Hi-hat (and, with a long decay, a crash): high-passed noise.
func cymbal(decay: Double, seconds: Double) -> [Float] {
    let n = Int(seconds * sampleRate)
    var out = [Float](repeating: 0, count: n)
    var previous: Float = 0
    for i in 0..<n {
        let t = Double(i) / sampleRate
        let x = noise.next()
        out[i] = (x - previous) * Float(exp(-t * decay)) * 0.5
        previous = x
    }
    return out
}

let kickSound = kick()
let hatSound = cymbal(decay: 48, seconds: 0.09)

// MARK: - Arrangement

/// Two-beat comping over a run of half-bar chords starting at `start`.
func accompany(_ harmony: [Chord], from start: Double, drums: Float) {
    for (half, chord) in harmony.enumerated() {
        let beat = start + Double(half) * 2
        // Tuba: root on 1, fifth on 3.
        let bassPitch = (half % 2 == 0 ? chord.root : chord.fifth) + transpose
        place(tuba(bassPitch, seconds: secondsPerBeat * 0.85), atBeat: beat, gain: 0.34, pan: 0)
        // Piano: short chord stabs on 2 and 4.
        for tone in chord.tones {
            place(piano(tone + transpose, seconds: secondsPerBeat * 0.45),
                  atBeat: beat + 1, gain: 0.085, pan: -0.35)
        }
        // Drums: kick on 1/3, snare on 2/4, swung eighth hats.
        place(kickSound, atBeat: beat, gain: 0.42 * drums, pan: 0)
        place(snare(), atBeat: beat + 1, gain: 0.13 * drums, pan: -0.1)
        for b in [0.0, 1.0] {
            place(hatSound, atBeat: beat + b, gain: 0.09 * drums, pan: 0.3)
            place(hatSound, atBeat: beat + b + 2.0 / 3.0, gain: 0.055 * drums, pan: 0.3)
        }
    }
}

/// A short snare pickup into the next section.
func fill(endingAt beat: Double, drums: Float) {
    for (i, offset) in [-2.0, -1.5, -1.0, -2.0 / 3.0, -1.0 / 3.0].enumerated() {
        place(snare(), atBeat: beat + offset, gain: (0.09 + 0.02 * Float(i)) * drums, pan: -0.1)
    }
}

// Intro: four bars of vamp, a fill, and the first verse's pickup lands on top.
accompany(introHarmony, from: 0, drums: 0.7)
fill(endingAt: introBeats, drums: 0.7)

for verse in 0..<verseCount {
    let start = verseStart(verse)
    let drums: Float = [0.75, 0.85, 0.92, 1.0][verse]
    var harmony = verseHarmony
    if verse == verseCount - 1 { harmony.removeLast(2) }   // the final hit replaces bar 16
    accompany(harmony, from: start, drums: drums)
    if verse < verseCount - 1 { fill(endingAt: start + verseBeats, drums: drums) }

    // Guide melody on trumpet, slightly detached, a little louder each verse.
    let guide: Float = 0.12 + 0.012 * Float(verse)
    for note in melody {
        place(trumpet(note.pitch + transpose, seconds: note.length * secondsPerBeat * 0.88),
              atBeat: start + note.beat, gain: guide, pan: 0.3)
    }
}

// Ending: the whole band on one sustained chord, with a crash.
let ringSeconds = 4 * secondsPerBeat
place(tuba(36 + transpose, seconds: ringSeconds), atBeat: finalHitBeat, gain: 0.34, pan: 0)
for tone in [60, 64, 67, 69] {
    place(piano(tone + transpose, seconds: ringSeconds), atBeat: finalHitBeat, gain: 0.09, pan: -0.35)
}
place(trumpet(72 + transpose, seconds: ringSeconds), atBeat: finalHitBeat, gain: 0.13, pan: 0.3)
place(kickSound, atBeat: finalHitBeat, gain: 0.5, pan: 0)
place(cymbal(decay: 1.6, seconds: 3.5), atBeat: finalHitBeat, gain: 0.16, pan: 0.2)

// MARK: - Room reverb (a small Freeverb: parallel combs into series allpasses)

func reverb(_ input: [Float], spread: Int) -> [Float] {
    let combs = [1116, 1188, 1277, 1356].map { $0 + spread }
    let allpasses = [556, 441].map { $0 + spread }
    var out = [Float](repeating: 0, count: input.count)
    for length in combs {
        var line = [Float](repeating: 0, count: length)
        var index = 0
        var damped: Float = 0
        for i in 0..<input.count {
            let y = line[index]
            damped = y * 0.75 + damped * 0.25
            line[index] = input[i] + damped * 0.8
            index = (index + 1) % length
            out[i] += y
        }
    }
    for length in allpasses {
        var line = [Float](repeating: 0, count: length)
        var index = 0
        for i in 0..<out.count {
            let buffered = line[index]
            let x = out[i]
            line[index] = x + buffered * 0.5
            out[i] = buffered - x
            index = (index + 1) % length
        }
    }
    return out
}

let wetLeft = reverb(left, spread: 0)
let wetRight = reverb(right, spread: 23)
for i in 0..<frameCount {
    left[i] += wetLeft[i] * 0.045
    right[i] += wetRight[i] * 0.045
}

// MARK: - Normalize and write

let peak = max(left.map(abs).max() ?? 1, right.map(abs).max() ?? 1)
let scale = Float(pow(10, -1.0 / 20)) / peak   // −1 dBFS

func writeWAV(to path: String) throws {
    var data = Data()
    func append<T: FixedWidthInteger>(_ value: T) {
        withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) }
    }
    let byteCount = UInt32(frameCount * 4)
    data.append(contentsOf: Array("RIFF".utf8)); append(UInt32(36) + byteCount)
    data.append(contentsOf: Array("WAVEfmt ".utf8)); append(UInt32(16))
    append(UInt16(1)); append(UInt16(2)); append(UInt32(sampleRate))
    append(UInt32(sampleRate) * 4); append(UInt16(4)); append(UInt16(16))
    data.append(contentsOf: Array("data".utf8)); append(byteCount)
    for i in 0..<frameCount {
        append(Int16(max(-1, min(1, left[i] * scale)) * 32767))
        append(Int16(max(-1, min(1, right[i] * scale)) * 32767))
    }
    try data.write(to: URL(fileURLWithPath: path))
}

func timestamp(_ seconds: Double) -> String {
    let centiseconds = Int((seconds * 100).rounded())
    return String(format: "[%02d:%02d.%02d]", centiseconds / 6000, (centiseconds / 100) % 60, centiseconds % 100)
}

func writeLRC(to path: String) throws {
    var lines = [
        "[ti:When the Saints Go Marching In]",
        "[ar:Traditional]",
        "[by:Melodash demo arrangement (public domain)]",
    ]
    for (verse, words) in verseLyrics.enumerated() {
        for (line, text) in words.enumerated() {
            let beat = verseStart(verse) + lineStartBeats[line]
            lines.append(timestamp(beat * secondsPerBeat) + text)
        }
    }
    try (lines.joined(separator: "\n") + "\n").write(toFile: path, atomically: true, encoding: .utf8)
}

let arguments = CommandLine.arguments
guard arguments.count == 3 else {
    print("usage: make-demo-song <out.wav> <out.lrc>")
    exit(64)
}
try writeWAV(to: arguments[1])
try writeLRC(to: arguments[2])
print(String(format: "Rendered %.1f s; peak normalized by %.2f dB.", totalSeconds, 20 * log10(Double(scale))))
