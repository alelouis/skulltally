import Foundation

/// What the home-screen widget shows: the standings of the latest game, small enough to pass
/// through shared UserDefaults. The app writes it after every change, the widget only reads it.
public struct LeaderboardSnapshot: Codable, Equatable, Sendable {
    public struct Row: Codable, Equatable, Sendable {
        public let rank: Int
        public let name: String
        public let total: Int
        /// Seat at the table, for the player's color.
        public let seat: Int

        public init(rank: Int, name: String, total: Int, seat: Int) {
            self.rank = rank
            self.name = name
            self.total = total
            self.seat = seat
        }
    }

    /// Rounds played so far, 0 to 10.
    public let roundsPlayed: Int
    public let isFinished: Bool
    /// Best first; equal totals share a rank.
    public let rows: [Row]
    public let updatedAt: Date

    public init(roundsPlayed: Int, isFinished: Bool, rows: [Row], updatedAt: Date) {
        self.roundsPlayed = roundsPlayed
        self.isFinished = isFinished
        self.rows = rows
        self.updatedAt = updatedAt
    }

    public init(game: Game, at date: Date = .now) {
        let seats = Dictionary(uniqueKeysWithValues: game.players.enumerated().map { ($1.id, $0) })
        self.init(roundsPlayed: game.rounds.filter(\.isComplete).count,
                  isFinished: game.isFinished,
                  rows: game.rankedStandings.map {
                      Row(rank: $0.rank, name: $0.player.name, total: $0.total, seat: seats[$0.player.id] ?? 0)
                  },
                  updatedAt: date)
    }

    /// Players in first place (several when tied), nobody before the first round is played.
    public var leaders: [Row] {
        roundsPlayed == 0 ? [] : rows.filter { $0.rank == 1 }
    }

    // MARK: Shared storage

    public static let appGroup = "group.com.alelouis.skulltally"
    private static let key = "leaderboard"

    public static func load(from defaults: UserDefaults? = UserDefaults(suiteName: appGroup)) -> LeaderboardSnapshot? {
        guard let data = defaults?.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(LeaderboardSnapshot.self, from: data)
    }

    public func save(to defaults: UserDefaults? = UserDefaults(suiteName: appGroup)) {
        defaults?.set(try? JSONEncoder().encode(self), forKey: Self.key)
    }

    public static func clear(in defaults: UserDefaults? = UserDefaults(suiteName: appGroup)) {
        defaults?.removeObject(forKey: key)
    }
}
