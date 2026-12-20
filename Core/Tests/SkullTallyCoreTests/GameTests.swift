import Foundation
import Testing
@testable import SkullTallyCore

@Suite("Game")
struct GameTests {
    let anne = Player(name: "Anne")
    let bart = Player(name: "Bart")
    let cleo = Player(name: "Cleo")

    /// Three rounds of a three-player game, scored by hand:
    ///
    ///          round 1        round 2                    round 3                       total
    ///   Anne   bid 1, took 1  bid 0, took 0              bid 2, took 2, SK took 1 pirate
    ///          +20            +20                        +40 +30 = +70                  110
    ///   Bart   bid 0, took 0  bid 1, took 2              bid 1, took 0, Rascal 10
    ///          +10            −10                        −10 −10 = −20                  −20
    ///   Cleo   bid 0, took 0  bid 1, took 0              bid 0, took 1
    ///          +10            −10                        −30                            −30
    ///
    /// Round 2 has 2 tricks (Bart took both); round 3 has 3 (Anne 2, Cleo 1).
    func sampleGame() -> Game {
        Game(players: [anne, bart, cleo], rounds: [
            Round(number: 1, entries: [
                anne.id: PlayerRound(bid: 1, tricks: 1),
                bart.id: PlayerRound(bid: 0, tricks: 0),
                cleo.id: PlayerRound(bid: 0, tricks: 0),
            ]),
            Round(number: 2, entries: [
                anne.id: PlayerRound(bid: 0, tricks: 0),
                bart.id: PlayerRound(bid: 1, tricks: 2),
                cleo.id: PlayerRound(bid: 1, tricks: 0),
            ]),
            Round(number: 3, entries: [
                anne.id: PlayerRound(bid: 2, tricks: 2, bonuses: Bonuses(piratesBySkullKing: 1)),
                bart.id: PlayerRound(bid: 1, tricks: 0, rascal: .ten),
                cleo.id: PlayerRound(bid: 0, tricks: 1),
            ]),
        ])
    }

    @Test("Totals match the hand-scored rounds")
    func totals() {
        let game = sampleGame()
        #expect(game.total(for: anne.id) == 110)
        #expect(game.total(for: bart.id) == -20)
        #expect(game.total(for: cleo.id) == -30)
        #expect(game.runningTotals(for: anne.id) == [20, 40, 110])
        #expect(game.runningTotals(for: bart.id) == [10, 0, -20])
    }

    @Test("Standings put the leader first")
    func standings() {
        #expect(sampleGame().standings.map(\.player.name) == ["Anne", "Bart", "Cleo"])
    }

    @Test("Ties keep seating order")
    func tiesKeepSeatingOrder() {
        // both make a 1-trick bid in round 1 (+20 each); Cleo misses
        let game = Game(players: [bart, anne, cleo], rounds: [
            Round(number: 1, entries: [
                bart.id: PlayerRound(bid: 1, tricks: 1),
                anne.id: PlayerRound(bid: 1, tricks: 1),
                cleo.id: PlayerRound(bid: 1, tricks: 0),
            ]),
        ])
        #expect(game.standings.map(\.player.name) == ["Bart", "Anne", "Cleo"])
    }

    @Test("Equal totals share a place, the next place skips")
    func rankedStandings() {
        let dan = Player(name: "Dan")
        let game = Game(players: [anne, bart, cleo, dan], rounds: [
            Round(number: 2, entries: [
                anne.id: PlayerRound(bid: 2, tricks: 2),  // +40
                bart.id: PlayerRound(bid: 0, tricks: 0),  // +20
                cleo.id: PlayerRound(bid: 0, tricks: 0),  // +20
                dan.id: PlayerRound(bid: 1, tricks: 0),   // −10
            ]),
        ])
        #expect(game.rankedStandings.map(\.rank) == [1, 2, 2, 4])
        #expect(game.rankedStandings.map(\.player.name) == ["Anne", "Bart", "Cleo", "Dan"])
    }

    @Test("Everyone tied shares first place")
    func allTied() {
        #expect(Game(players: [anne, bart, cleo]).rankedStandings.map(\.rank) == [1, 1, 1])
    }

    @Test("The deal passes along the table")
    func dealer() {
        let game = Game(players: [anne, bart, cleo])
        #expect((1...7).map { game.dealer(forRound: $0)?.name } == ["Anne", "Bart", "Cleo", "Anne", "Bart", "Cleo", "Anne"])
        #expect(game.dealer(forRound: 0) == nil)
        #expect(Game(players: []).dealer(forRound: 1) == nil)
    }

    @Test("A rematch keeps the seats and starts from scratch")
    func rematch() {
        let old = sampleGame()
        let new = old.rematch()
        #expect(new.players.map(\.name) == ["Anne", "Bart", "Cleo"])
        #expect(new.id != old.id)
        #expect(new.rounds.isEmpty)
    }

    @Test("Next round advances only on completed rounds")
    func nextRound() {
        var game = sampleGame()
        #expect(game.nextRoundNumber == 4)
        game.rounds.append(Round(number: 4, entries: [anne.id: PlayerRound(bid: 2)]))
        #expect(game.nextRoundNumber == 4)
        #expect(game.total(for: anne.id) == 110)  // a round in progress adds nothing
        #expect(!game.isFinished)
    }

    @Test("Bids open the next round")
    func setBidsOpensRound() {
        var game = sampleGame()
        #expect(game.currentRound == nil)
        game.setBids([anne.id: 2, bart.id: 1])
        #expect(game.rounds.count == 4)
        #expect(game.currentRound?.number == 4)
        #expect(game.currentRound?.entries[anne.id]?.bid == 2)
        #expect(game.currentRound?.entries[cleo.id]?.bid == 0)  // missing → 0
        #expect(game.nextRoundNumber == 4)  // not complete until tricks are in
    }

    @Test("Changing bids keeps the round and what was entered")
    func setBidsTwice() {
        var game = Game(players: [anne, bart])
        game.setBids([anne.id: 1, bart.id: 0])
        game.rounds[0].entries[anne.id]?.bonuses = Bonuses(black14: true)
        game.setBids([anne.id: 0, bart.id: 1])
        #expect(game.rounds.count == 1)
        #expect(game.rounds[0].entries[anne.id] == PlayerRound(bid: 0, bonuses: Bonuses(black14: true)))
        #expect(game.rounds[0].entries[bart.id]?.bid == 1)
    }

    @Test("Results complete the round and open the next one")
    func updateCurrentRound() {
        var game = Game(players: [anne, bart])
        game.setBids([anne.id: 1, bart.id: 0])
        var round = game.currentRound!
        round.entries[anne.id]?.tricks = 1
        round.entries[bart.id]?.tricks = 0
        round.entries[anne.id]?.bonuses = Bonuses(black14: true)
        game.updateCurrentRound(round)
        #expect(game.currentRound == nil)
        #expect(game.nextRoundNumber == 2)
        #expect(game.total(for: anne.id) == 40)
        #expect(game.total(for: bart.id) == 10)
    }

    @Test("Results for another round are ignored")
    func updateWrongRound() {
        var game = Game(players: [anne])
        game.setBids([anne.id: 1])
        game.updateCurrentRound(Round(number: 2, entries: [anne.id: PlayerRound(bid: 2, tricks: 2)]))
        #expect(game.rounds.count == 1)
        #expect(game.currentRound?.number == 1)
    }

    @Test("Fixing a past round updates the totals")
    func replaceRound() {
        var game = sampleGame()
        var round = game.rounds[1]
        round.entries[bart.id] = PlayerRound(bid: 2, tricks: 2)  // was bid 1, took 2: −10 → +40
        game.replaceRound(round)
        #expect(game.total(for: bart.id) == -20 + 50)
        #expect(game.runningTotals(for: bart.id) == [10, 50, 30])
    }

    @Test("A past round can't be left without results")
    func replaceRoundStaysComplete() {
        var game = sampleGame()
        var round = game.rounds[0]
        round.entries[anne.id]?.tricks = nil
        game.replaceRound(round)
        #expect(game.rounds[0].isComplete)
        #expect(game.nextRoundNumber == 4)
    }

    @Test("No bids after the last round")
    func setBidsWhenFinished() {
        let rounds = (1...10).map { n in Round(number: n, entries: [anne.id: PlayerRound(bid: 0, tricks: 0)]) }
        var game = Game(players: [anne], rounds: rounds)
        game.setBids([anne.id: 1])
        #expect(game.rounds.count == 10)
    }

    @Test("Game finishes after ten rounds")
    func finishes() {
        let rounds = (1...10).map { n in
            Round(number: n, entries: [anne.id: PlayerRound(bid: n, tricks: n)])
        }
        let game = Game(players: [anne], rounds: rounds)
        #expect(game.isFinished)
        #expect(game.total(for: anne.id) == 20 * (1...10).reduce(0, +))  // 1100
    }

    @Test("Trick total must match the round, minus Kraken tricks")
    func trickTotal() {
        var round = Round(number: 3, entries: [
            anne.id: PlayerRound(bid: 1, tricks: 1),
            bart.id: PlayerRound(bid: 1, tricks: 1),
        ])
        #expect(round.issues == [.trickTotal(taken: 2, expected: 3)])
        round.krakenTricks = 1
        #expect(round.issues.isEmpty)
    }

    @Test("Bids and tricks outside the round are flagged")
    func outOfRange() {
        let round = Round(number: 2, entries: [anne.id: PlayerRound(bid: 3, tricks: 2)])
        #expect(round.issues.contains(.bidOutOfRange(anne.id)))
        #expect(!round.issues.contains(.tricksOutOfRange(anne.id)))
    }

    @Test("Game survives a save and reload")
    func codable() throws {
        let game = sampleGame()
        let data = try JSONEncoder().encode(game)
        let decoded = try JSONDecoder().decode(Game.self, from: data)
        #expect(decoded == game)
    }
}
