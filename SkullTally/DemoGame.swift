#if DEBUG
import SkullTallyCore

extension Game {
    /// Four players, nine rounds played, bids of round 10 in: to try the results screen,
    /// the score table and the final screen without playing a whole game.
    static var demo: Game {
        let players = ["Anne", "Bart", "Cléo", "Léon"].map { Player(name: $0) }
        var game = Game(players: players)
        for number in 1...9 {
            // a deterministic spread: player i takes about number / 4 tricks, the rest go to player 0
            var tricks = players.indices.map { i in i == 0 ? 0 : (number + i) / 4 }
            tricks[0] = number - tricks.dropFirst().reduce(0, +)
            var round = Round(number: number)
            for (i, player) in players.enumerated() {
                let bid = (number + i).isMultiple(of: 3) ? tricks[i] + 1 : tricks[i]
                round.entries[player.id] = PlayerRound(
                    bid: min(bid, number), tricks: tricks[i],
                    bonuses: Bonuses(colored14s: number.isMultiple(of: 4) ? 1 : 0,
                                     piratesBySkullKing: (number + i) % 5 == 0 ? 1 : 0))
            }
            game.rounds.append(round)
        }
        game.setBids(Dictionary(uniqueKeysWithValues: players.enumerated().map { ($1.id, [4, 2, 3, 1][$0]) }))
        return game
    }
}
#endif
