import Testing
@testable import SkullTallyCore

@Suite("Round scoring")
struct ScoringTests {
    @Test("Bid made: 20 per trick", arguments: [(1, 20), (3, 60), (7, 140)])
    func madeBid(bid: Int, expected: Int) {
        #expect(PlayerRound(bid: bid, tricks: bid).score(roundNumber: 8) == expected)
    }

    @Test("Bid missed: −10 per trick off, either way")
    func missedBid() {
        #expect(PlayerRound(bid: 3, tricks: 1).score(roundNumber: 5) == -20)
        #expect(PlayerRound(bid: 2, tricks: 5).score(roundNumber: 5) == -30)
    }

    @Test("Zero bid: ±10 × round number")
    func zeroBid() {
        #expect(PlayerRound(bid: 0, tricks: 0).score(roundNumber: 1) == 10)
        #expect(PlayerRound(bid: 0, tricks: 0).score(roundNumber: 7) == 70)
        #expect(PlayerRound(bid: 0, tricks: 1).score(roundNumber: 7) == -70)
        // missing a zero bid by several tricks costs the same
        #expect(PlayerRound(bid: 0, tricks: 4).score(roundNumber: 7) == -70)
    }

    @Test("No score until tricks are entered")
    func pending() {
        #expect(PlayerRound(bid: 2).score(roundNumber: 3) == nil)
    }

    @Test("Each bonus on its own")
    func eachBonus() {
        #expect(Bonuses(colored14s: 2).points == 20)
        #expect(Bonuses(black14: true).points == 20)
        #expect(Bonuses(mermaidsByPirate: 1).points == 20)
        #expect(Bonuses(piratesBySkullKing: 3).points == 90)
        #expect(Bonuses(skullKingByMermaid: true).points == 40)
        #expect(Bonuses(lootAlliances: 2).points == 40)
    }

    @Test("Bonuses count only when the bid is made")
    func bonusesNeedMadeBid() {
        let bonuses = Bonuses(colored14s: 1, black14: true, piratesBySkullKing: 2)  // 10 + 20 + 60
        #expect(PlayerRound(bid: 2, tricks: 2, bonuses: bonuses).score(roundNumber: 4) == 40 + 90)
        #expect(PlayerRound(bid: 2, tricks: 3, bonuses: bonuses).score(roundNumber: 4) == -10)
    }

    @Test("Zero bid made still collects loot")
    func zeroBidLoot() {
        let entry = PlayerRound(bid: 0, tricks: 0, bonuses: Bonuses(lootAlliances: 1))
        #expect(entry.score(roundNumber: 3) == 30 + 20)
    }

    @Test("Rascal wager is won or lost with the bid")
    func rascal() {
        #expect(PlayerRound(bid: 1, tricks: 1, rascal: .twenty).score(roundNumber: 2) == 40)
        #expect(PlayerRound(bid: 1, tricks: 0, rascal: .twenty).score(roundNumber: 2) == -30)
        #expect(PlayerRound(bid: 0, tricks: 0, rascal: .ten).score(roundNumber: 2) == 30)
        #expect(PlayerRound(bid: 1, tricks: 1, rascal: .none).score(roundNumber: 2) == 20)
    }
}
