//
//  SharedComponents.swift
//  Melodash
//
//  Small view atoms shared across screens — artwork/avatar rendering plus the
//  reusable chip, section label, and back affordance — factored out of the
//  individual views so they live in one place.
//

import SwiftUI
#if canImport(AppKit)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif

/// Album art for a song: the remote artwork when available, otherwise a
/// deterministic hue-from-title gradient with a music-note glyph. `cornerRadius`
/// is explicit so each call site keeps its own rounding.
struct SongArtworkView: View {
    let song: Song
    let size: CGFloat
    var cornerRadius: CGFloat

    var body: some View {
        Group {
            if let urlString = song.artworkURLString, let url = URL(string: urlString) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().aspectRatio(contentMode: .fill)
                    default:
                        fallback
                    }
                }
            } else {
                fallback
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
    }

    private var fallback: some View {
        let hue = Double(abs(song.title.hashValue) % 100) / 100.0
        return RoundedRectangle(cornerRadius: cornerRadius)
            .fill(LinearGradient(
                colors: [
                    Color(hue: hue, saturation: 0.5, brightness: 0.72),
                    Color(hue: hue, saturation: 0.62, brightness: 0.43),
                ],
                startPoint: .topLeading, endPoint: .bottomTrailing
            ))
            .overlay {
                Image(systemName: "music.note")
                    .font(.system(size: size * 0.3))
                    .foregroundStyle(.white.opacity(0.85))
            }
    }
}

/// A square browse-genre tile image: the bundled `genre-<name>` asset when one
/// has been added, otherwise a deterministic gradient tile stamped with the
/// genre name so the Genre screen works before real artwork exists.
struct GenreTileArtwork: View {
    let genre: DisplayGenre
    let size: CGFloat
    var cornerRadius: CGFloat = 16

    var body: some View {
        ZStack {
            if imageExists {
                Image(genre.imageName)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                fallback
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius)
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        )
    }

    private var imageExists: Bool {
        #if canImport(AppKit)
        NSImage(named: genre.imageName) != nil
        #elseif canImport(UIKit)
        UIImage(named: genre.imageName) != nil
        #else
        false
        #endif
    }

    private var fallback: some View {
        let hue = Double(abs(genre.rawValue.hashValue) % 100) / 100.0
        return LinearGradient(
            colors: [
                Color(hue: hue, saturation: 0.55, brightness: 0.7),
                Color(hue: hue, saturation: 0.72, brightness: 0.4),
            ],
            startPoint: .topLeading, endPoint: .bottomTrailing
        )
        .overlay {
            Text(genre.displayName.uppercased())
                .font(.orbitronBold(size: max(12, size * 0.12)))
                .foregroundStyle(.white.opacity(0.9))
                .multilineTextAlignment(.center)
                .padding(8)
        }
    }
}

/// A player's avatar emoji filling a `size`-point square, or the dimmed
/// placeholder when none has been chosen yet.
struct AvatarImage: View {
    let avatar: Avatar?
    let size: CGFloat
    var placeholderOpacity: Double = 0.4

    var body: some View {
        if let avatar {
            Text(avatar.emoji)
                .font(.system(size: size * 0.82))
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .frame(width: size, height: size)
                .accessibilityLabel(avatar.name)
        } else {
            Image("avatar-placeholder")
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size)
                .opacity(placeholderOpacity)
        }
    }
}

// MARK: - "… SELECTING" chip

/// The neon capsule that names whose turn it is to pick (e.g. "• P1 SELECTING").
struct SelectingChip: View {
    /// The subject shown before "SELECTING" — a player tag or name, uppercased.
    let subject: String

    var body: some View {
        Text("• \(subject) SELECTING")
            .font(.poppinsBold(size: 12))
            .foregroundStyle(Color.melodashBlue)
            .padding(.horizontal, 14)
            .padding(.vertical, 5)
            .background(Capsule().stroke(Color.melodashBlue, lineWidth: Stroke.thin))
            .meloGlowText()
    }
}

// MARK: - Section label

/// An uppercase Orbitron micro-header (sidebar groups, screen sub-headers).
struct SectionLabel: View {
    let text: String
    var size: CGFloat = 11
    var opacity: Double = 0.4

    var body: some View {
        Text(text)
            .font(.orbitronBold(size: size))
            .foregroundStyle(.white.opacity(opacity))
    }
}

// MARK: - Back affordance

/// A small top-left back chevron used across the wizard screens.
struct BackButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "chevron.backward")
                .font(.title2.weight(.semibold))
                .padding(12)
        }
        .buttonStyle(.plain)
        .foregroundStyle(.white)
        .padding(8)
    }
}
