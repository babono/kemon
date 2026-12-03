//
//  Player.swift
//  Melodash
//
//  The battle participants. Ephemeral — a battle is a single sitting, so these
//  aren't persisted (unlike the `Song` catalog).
//

import Foundation

/// A pickable player avatar: a standard emoji, drawn with the system emoji
/// font like any other text. (Not Memoji images: those are Apple's artwork.)
struct Avatar: Identifiable, Equatable {
    let id: Int
    let emoji: String
    /// What VoiceOver reads for this avatar.
    let name: String

    private static let choices: [(emoji: String, name: String)] = [
        ("👽", "Alien"), ("🤖", "Robot"), ("👾", "Space Invader"), ("🧑‍🚀", "Astronaut"),
        ("🐱", "Cat"), ("🐶", "Dog"), ("🦊", "Fox"), ("🐼", "Panda"),
        ("🐸", "Frog"), ("🐙", "Octopus"), ("🦄", "Unicorn"), ("🐵", "Monkey"),
    ]

    static let catalog: [Avatar] = choices.enumerated().map { index, choice in
        Avatar(id: index, emoji: choice.emoji, name: choice.name)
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
