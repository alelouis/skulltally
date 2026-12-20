import Foundation
import SkullTallyCore
import SwiftData

/// A game on disk. The game itself is stored as JSON: the scoring model stays plain Swift
/// (and testable on the Mac), SwiftData only keeps what lists and queries need next to it.
@Model
final class SavedGame {
    @Attribute(.unique) var id: UUID
    var startedAt: Date
    var updatedAt: Date
    var isFinished: Bool
    var playerNames: [String]
    var data: Data

    init(game: Game) throws {
        id = game.id
        startedAt = game.startedAt
        updatedAt = .now
        isFinished = game.isFinished
        playerNames = game.players.map(\.name)
        data = try JSONEncoder().encode(game)
    }

    func update(from game: Game) throws {
        data = try JSONEncoder().encode(game)
        updatedAt = .now
        isFinished = game.isFinished
        playerNames = game.players.map(\.name)
    }

    var game: Game? {
        try? JSONDecoder().decode(Game.self, from: data)
    }
}
