//
//  SongImporter.swift
//  Melodash
//
//  Imports a user-picked local audio file into the catalog as an `.imported`
//  Song. Reads title / artist / genre from the file's embedded metadata (with
//  filename fallbacks) and auto-classifies the genre into one of our scoring
//  buckets. The file is re-opened across launches via a security-scoped
//  bookmark — see `Song.importedURL`.
//
//  Lyrics for imported songs are the user's own `.lrc` files: picked together
//  with the audio (paired by file name) or attached later. They are parsed and
//  stored on the Song, so only the audio needs a bookmark.
//

import Foundation
import SwiftData
import AVFoundation
import UniformTypeIdentifiers

enum SongImporter {

    /// Audio file types the picker accepts.
    static let contentTypes: [UTType] = [.audio, .mp3, .mpeg4Audio, .wav, .aiff]

    /// Synced-lyrics files. `.lrc` has no system-declared type, so this is a
    /// dynamic type that still matches by extension in the open panel.
    static let lyricsType = UTType(filenameExtension: "lrc", conformingTo: .text) ?? .plainText

    /// What the Add Song picker accepts: audio, plus optional `.lrc` files.
    static let importTypes: [UTType] = contentTypes + [lyricsType]

    /// The outcome of importing a picker selection.
    struct BatchResult {
        var imported: [Song] = []
        /// Audio files that couldn't be imported.
        var failedFiles: [String] = []
        /// `.lrc` files picked with no audio file of the same name.
        var unmatchedLyrics: [String] = []
        /// `.lrc` files that matched a song but had no timed lines.
        var unreadableLyrics: [String] = []
    }

    /// Imports a mixed selection of audio and `.lrc` files. Each `.lrc` is
    /// paired with the audio file of the same name (`Song.mp3` + `Song.lrc`).
    @MainActor
    static func importFiles(_ urls: [URL], into context: ModelContext) async -> BatchResult {
        var result = BatchResult()
        let isLyrics: (URL) -> Bool = { $0.pathExtension.lowercased() == "lrc" }

        var lyricsByName: [String: URL] = [:]
        for url in urls where isLyrics(url) {
            lyricsByName[pairingKey(url)] = url
        }

        for url in urls where !isLyrics(url) {
            let lyricsURL = lyricsByName.removeValue(forKey: pairingKey(url))
            guard let song = await importFile(at: url, into: context) else {
                result.failedFiles.append(url.lastPathComponent)
                continue
            }
            if let lyricsURL {
                if let lines = LyricsLoader.loadLRC(at: lyricsURL) {
                    song.lyrics = lines
                } else {
                    result.unreadableLyrics.append(lyricsURL.lastPathComponent)
                }
            }
            result.imported.append(song)
        }
        result.unmatchedLyrics = lyricsByName.values.map(\.lastPathComponent).sorted()
        try? context.save()
        return result
    }

    /// Replaces `song`'s lyrics with those in the `.lrc` at `url`. Returns
    /// false (leaving the song untouched) if the file has no timed lines.
    @MainActor
    @discardableResult
    static func attachLyrics(from url: URL, to song: Song, in context: ModelContext) -> Bool {
        guard let lines = LyricsLoader.loadLRC(at: url) else { return false }
        song.lyrics = lines
        try? context.save()
        return true
    }

    /// File name without extension, case-insensitive — how audio and `.lrc`
    /// files are paired.
    private static func pairingKey(_ url: URL) -> String {
        url.deletingPathExtension().lastPathComponent.lowercased()
    }

    /// Imports the file at `url` into `context`. Returns the created Song, or
    /// nil if a security-scoped bookmark couldn't be made (without it the file
    /// won't be reachable on a later launch).
    @MainActor
    @discardableResult
    static func importFile(at url: URL, into context: ModelContext) async -> Song? {
        let didScope = url.startAccessingSecurityScopedResource()
        defer { if didScope { url.stopAccessingSecurityScopedResource() } }

        #if os(macOS)
        let bookmark = try? url.bookmarkData(options: [.withSecurityScope],
                                             includingResourceValuesForKeys: nil,
                                             relativeTo: nil)
        #else
        let bookmark = try? url.bookmarkData(options: [],
                                             includingResourceValuesForKeys: nil,
                                             relativeTo: nil)
        #endif
        guard let bookmark else { return nil }

        let meta = await readMetadata(url: url)

        let song = Song(
            title: meta.title,
            artist: meta.artist,
            audioFileName: url.deletingPathExtension().lastPathComponent,
            audioFileExtension: url.pathExtension.isEmpty ? "m4a" : url.pathExtension,
            genre: SongGenre.classify(from: meta.genreNames),
            lyrics: siblingLyrics(for: url) ?? [],
            source: .imported,
            importedBookmark: bookmark,
            durationSeconds: meta.duration,
            displayGenre: DisplayGenre.classify(from: meta.genreNames)
        )
        context.insert(song)
        try? context.save()
        return song
    }

    /// A `.lrc` sitting next to the audio file with the same name. Only
    /// readable when the app isn't sandboxed (the direct-download build); in
    /// the sandbox the user has to pick the `.lrc` explicitly, and this
    /// quietly finds nothing.
    private static func siblingLyrics(for audioURL: URL) -> [LyricLine]? {
        let lrc = audioURL.deletingPathExtension().appendingPathExtension("lrc")
        return LyricsLoader.loadLRC(at: lrc)
    }

    // MARK: - Metadata

    private struct Meta {
        var title: String
        var artist: String
        var genreNames: [String]
        var duration: Double?
    }

    private static func readMetadata(url: URL) async -> Meta {
        var title = url.deletingPathExtension().lastPathComponent
        var artist = "Local file"
        var genreNames: [String] = []

        let asset = AVURLAsset(url: url)

        // Track length, when readable.
        var duration: Double? = nil
        if let cm = try? await asset.load(.duration) {
            let seconds = CMTimeGetSeconds(cm)
            if seconds.isFinite, seconds > 0 { duration = seconds }
        }

        // Title / artist live in common metadata across formats.
        if let common = try? await asset.load(.commonMetadata) {
            for item in common {
                switch item.commonKey {
                case .commonKeyTitle:
                    if let v = try? await item.load(.stringValue), !v.isEmpty { title = v }
                case .commonKeyArtist:
                    if let v = try? await item.load(.stringValue), !v.isEmpty { artist = v }
                default:
                    break
                }
            }
        }

        // Genre tags are format-specific (ID3 TCON, iTunes genre, QuickTime).
        let genreIDs: Set<AVMetadataIdentifier> = [
            .id3MetadataContentType,
            .iTunesMetadataUserGenre,
            .iTunesMetadataPredefinedGenre,
            .quickTimeMetadataGenre
        ]
        if let formats = try? await asset.load(.availableMetadataFormats) {
            for format in formats {
                guard let items = try? await asset.loadMetadata(for: format) else { continue }
                for item in items where item.identifier.map(genreIDs.contains) ?? false {
                    if let v = try? await item.load(.stringValue), !v.isEmpty {
                        genreNames.append(v)
                    }
                }
            }
        }

        return Meta(title: title, artist: artist, genreNames: genreNames, duration: duration)
    }
}
