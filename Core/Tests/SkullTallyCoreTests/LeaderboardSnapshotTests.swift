import Foundation
import Testing
@testable import SkullTallyCore

@Suite("Widget snapshot")
struct LeaderboardSnapshotTests {
    @Test("Rows follow the standings and keep each player's seat")
    func rows() {
        let players = ["Anne", "Bart", "Cleo"].map { Player(name: $0) }
        var game = Game(players: players)
        game.setBids([players[0].id: 0, players[1].id: 1, players[2].id: 0])
        var round = game.currentRound!
        round.entries[players[0].id]!.tricks = 0
        round.entries[players[1].id]!.tricks = 1
        round.entries[players[2].id]!.tricks = 0
        game.updateCurrentRound(round)

        let snapshot = LeaderboardSnapshot(game: game)
        #expect(snapshot.roundsPlayed == 1)
        #expect(!snapshot.isFinished)
        // Bart 20, Anne and Cleo 10 each (a made zero bid in round 1)
        #expect(snapshot.rows.map(\.name) == ["Bart", "Anne", "Cleo"])
        #expect(snapshot.rows.map(\.rank) == [1, 2, 2])
        #expect(snapshot.rows.map(\.seat) == [1, 0, 2])
        #expect(snapshot.leaders.map(\.name) == ["Bart"])
    }

    @Test("Nobody leads before the first round")
    func noLeaderYet() {
        let snapshot = LeaderboardSnapshot(game: Game(players: [Player(name: "Anne"), Player(name: "Bart")]))
        #expect(snapshot.leaders.isEmpty)
    }

    @Test("Survives a round trip through UserDefaults")
    func roundTrip() throws {
        let defaults = try #require(UserDefaults(suiteName: "test-\(UUID())"))
        #expect(LeaderboardSnapshot.load(from: defaults) == nil)
        let snapshot = LeaderboardSnapshot(roundsPlayed: 3, isFinished: false,
                                           rows: [.init(rank: 1, name: "Anne", total: 60, seat: 0)],
                                           updatedAt: Date(timeIntervalSince1970: 1_000))
        snapshot.save(to: defaults)
        #expect(LeaderboardSnapshot.load(from: defaults) == snapshot)
        LeaderboardSnapshot.clear(in: defaults)
        #expect(LeaderboardSnapshot.load(from: defaults) == nil)
    }
}
