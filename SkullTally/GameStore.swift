import Observation
import SkullTallyCore

/// The game being played. Kept in memory for now: saving comes in step 4.
@Observable
final class GameStore {
    static let playerRange = 2...8

    var game: Game?

    func start(names: [String]) {
        game = Game(players: names.map { Player(name: $0) })
    }

    func setBids(_ bids: [Player.ID: Int]) {
        game?.setBids(bids)
    }

    func quit() {
        game = nil
    }
}
