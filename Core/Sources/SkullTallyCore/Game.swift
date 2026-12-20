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

    /// Players with their totals, best first. Ties keep seating order.
    public var standings: [(player: Player, total: Int)] {
        players.enumerated()
            .map { (index: $0.offset, player: $0.element, total: total(for: $0.element.id)) }
            .sorted { $0.total != $1.total ? $0.total > $1.total : $0.index < $1.index }
            .map { ($0.player, $0.total) }
    }
}
