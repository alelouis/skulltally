import Foundation

public struct Player: Codable, Hashable, Identifiable, Sendable {
    public var id: UUID
    public var name: String

    public init(id: UUID = UUID(), name: String) {
        self.id = id
        self.name = name
    }
}

/// One round: round n deals n cards, so there are n tricks to win.
public struct Round: Codable, Hashable, Sendable {
    public var number: Int
    public var entries: [Player.ID: PlayerRound]
    /// Tricks thrown away by the Kraken: nobody wins them.
    public var krakenTricks: Int

    public init(number: Int, entries: [Player.ID: PlayerRound] = [:], krakenTricks: Int = 0) {
        self.number = number
        self.entries = entries
        self.krakenTricks = krakenTricks
    }

    public var isComplete: Bool {
        !entries.isEmpty && entries.values.allSatisfy { $0.tricks != nil }
    }

    public func score(for player: Player.ID) -> Int? {
        entries[player]?.score(roundNumber: number)
    }

    /// Problems worth showing at the table before the round is saved.
    public var issues: [RoundIssue] {
        var issues: [RoundIssue] = []
        for (player, entry) in entries {
            if entry.bid < 0 || entry.bid > number {
                issues.append(.bidOutOfRange(player))
            }
            if let tricks = entry.tricks, tricks < 0 || tricks > number {
                issues.append(.tricksOutOfRange(player))
            }
        }
        if isComplete {
            let taken = entries.values.reduce(0) { $0 + ($1.tricks ?? 0) }
            let expected = number - krakenTricks
            if taken != expected {
                issues.append(.trickTotal(taken: taken, expected: expected))
            }
        }
        return issues
    }
}

public enum RoundIssue: Hashable, Sendable {
    case bidOutOfRange(Player.ID)
    case tricksOutOfRange(Player.ID)
    /// The tricks entered don't add up to the tricks played in the round.
    case trickTotal(taken: Int, expected: Int)
}

public struct Game: Codable, Hashable, Identifiable, Sendable {
    public static let roundCount = 10

    public var id: UUID
    public var startedAt: Date
    public var players: [Player]
    public var rounds: [Round]

    public init(id: UUID = UUID(), startedAt: Date = .now, players: [Player], rounds: [Round] = []) {
        self.id = id
        self.startedAt = startedAt
        self.players = players
        self.rounds = rounds
    }

    /// The number of the round to play next, or nil once all rounds are complete.
    public var nextRoundNumber: Int? {
        let done = rounds.filter(\.isComplete).count
        return done < Self.roundCount ? done + 1 : nil
    }

    public var isFinished: Bool { nextRoundNumber == nil }

    /// Who deals a round: the first player deals round 1, then the deal passes along the table.
    public func dealer(forRound number: Int) -> Player? {
        guard !players.isEmpty, number >= 1 else { return nil }
        return players[(number - 1) % players.count]
    }

    /// A new game with the same players in the same seats.
    public func rematch() -> Game {
        Game(players: players.map { Player(name: $0.name) })
    }

    /// The round whose bids are in but whose tricks aren't, if any.
    public var currentRound: Round? {
        guard let last = rounds.last, !last.isComplete else { return nil }
        return last
    }

    /// Replaces the round being played (same number) with the one given, usually with its
    /// tricks and bonuses filled in. Does nothing if no round is being played.
    public mutating func updateCurrentRound(_ round: Round) {
        guard let last = rounds.indices.last, !rounds[last].isComplete,
              rounds[last].number == round.number else { return }
        rounds[last] = round
    }

    /// Replaces a round already in the game (same number), to fix a mistake after the fact.
    /// A completed round must stay complete, so that later rounds keep their place.
    public mutating func replaceRound(_ round: Round) {
        guard let index = rounds.firstIndex(where: { $0.number == round.number }),
              round.isComplete || !rounds[index].isComplete else { return }
        rounds[index] = round
    }

    /// Records the bids for the next round, or replaces them in the round being played
    /// (tricks and bonuses already entered are kept). Missing players bid 0.
    public mutating func setBids(_ bids: [Player.ID: Int]) {
        if let last = rounds.indices.last, !rounds[last].isComplete {
            for player in players {
                rounds[last].entries[player.id, default: PlayerRound(bid: 0)].bid = bids[player.id] ?? 0
            }
        } else if let number = nextRoundNumber {
            var round = Round(number: number)
            for player in players {
                round.entries[player.id] = PlayerRound(bid: bids[player.id] ?? 0)
            }
            rounds.append(round)
        }
    }

    /// Total of the completed rounds for one player.
    public func total(for player: Player.ID) -> Int {
        rounds.reduce(0) { $0 + ($1.score(for: player) ?? 0) }
    }

    /// Running total after each completed round, for charts and the score table.
    public func runningTotals(for player: Player.ID) -> [Int] {
        var sum = 0
        return rounds.filter(\.isComplete).map { round in
            sum += round.score(for: player) ?? 0
            return sum
        }
    }

    /// Standings with each player's place: equal totals share a place, and the next place
    /// skips accordingly (1, 2, 2, 4).
    public var rankedStandings: [Standing] {
        var result: [Standing] = []
        for (index, row) in standings.enumerated() {
            let rank = if let previous = result.last, previous.total == row.total { previous.rank } else { index + 1 }
            result.append(Standing(rank: rank, player: row.player, total: row.total))
        }
        return result
    }

    /// Players with their totals, best first. Ties keep seating order.
    public var standings: [(player: Player, total: Int)] {
        players.enumerated()
            .map { (index: $0.offset, player: $0.element, total: total(for: $0.element.id)) }
            .sorted { $0.total != $1.total ? $0.total > $1.total : $0.index < $1.index }
            .map { ($0.player, $0.total) }
    }
}

/// A player's place in the standings.
public struct Standing: Hashable, Sendable {
    public let rank: Int
    public let player: Player
    public let total: Int
}
