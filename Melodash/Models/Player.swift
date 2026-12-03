//
//  Player.swift
//  Melodash
//
//  The battle participants. Ephemeral — a battle is a single sitting, so these
//  aren't persisted (unlike the `Song` catalog).
//

import Foundation

/// A pickable player avatar. The art is drawn by `scripts/make-avatars.swift`;
/// `names` must stay in the same order as the characters there.
struct Avatar: Identifiable, Equatable {
    let id: Int
    let imageName: String
    /// What VoiceOver reads for this avatar.
    let name: String

    private static let names = [
        "Green Alien", "Purple Cyclops", "Astronaut", "Robot",
        "Three-Eyed Blob", "Space Cat", "Headphone Alien", "Star",
        "Octopus", "Ringed Planet", "Moon", "UFO Pilot",
    ]

    static let catalog: [Avatar] = names.enumerated().map { index, name in
        Avatar(id: index, imageName: "avatar-\(index + 1)", name: name)
    }
}

/// One battle participant.
struct Player: Identifiable {
    let id = UUID()
    var name: String
    var avatar: Avatar?
    /// One score per turn taken (index = round - 1).
    var scores: [Int] = []

    var total: Int { scores.reduce(0, +) }
    /// Mean score across the turns taken (0 if none yet), rounded to a whole
    /// number — the 0–100 figure the results and finale screens display.
    var average: Int {
        scores.isEmpty ? 0 : Int((Double(total) / Double(scores.count)).rounded())
    }
    /// A display name that's never empty.
    var displayName: String {
        name.trimmingCharacters(in: .whitespaces).isEmpty ? "Singer" : name
    }
}
