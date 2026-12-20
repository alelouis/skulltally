// Scoring rules (newer edition):
//   bid made, bid > 0   +20 per trick bid, plus bonuses
//   bid made, bid = 0   +10 × round number, plus bonuses
//   bid missed, bid > 0 −10 per trick off (no bonuses)
//   bid missed, bid = 0 −10 × round number (no bonuses)
// Bonuses count only when the bid is made. The Rascal wager is won when the bid is made
// and lost when it is missed.

/// Bonus points earned by one player in one round. Only scored when the bid is made.
public struct Bonuses: Codable, Hashable, Sendable {
    /// Yellow, purple and green 14s captured (+10 each).
    public var colored14s: Int
    /// Black 14 captured (+20).
    public var black14: Bool
    /// Mermaids captured with a pirate (+20 each).
    public var mermaidsByPirate: Int
    /// Pirates captured with the Skull King (+30 each).
    public var piratesBySkullKing: Int
    /// Skull King captured with a mermaid (+40).
    public var skullKingByMermaid: Bool
    /// Loot alliances where both players made their bid (+20 each).
    public var lootAlliances: Int

    public init(
        colored14s: Int = 0,
        black14: Bool = false,
        mermaidsByPirate: Int = 0,
        piratesBySkullKing: Int = 0,
        skullKingByMermaid: Bool = false,
        lootAlliances: Int = 0
    ) {
        self.colored14s = colored14s
        self.black14 = black14
        self.mermaidsByPirate = mermaidsByPirate
        self.piratesBySkullKing = piratesBySkullKing
        self.skullKingByMermaid = skullKingByMermaid
        self.lootAlliances = lootAlliances
    }

    public static let none = Bonuses()

    public var points: Int {
        colored14s * 10
            + (black14 ? 20 : 0)
            + mermaidsByPirate * 20
            + piratesBySkullKing * 30
            + (skullKingByMermaid ? 40 : 0)
            + lootAlliances * 20
    }
}

/// The Rascal wager: 0, 10 or 20 points, won if the bid is made, lost otherwise.
public enum RascalWager: Int, Codable, CaseIterable, Sendable {
    case none = 0
    case ten = 10
    case twenty = 20
}

/// What one player bid and took in one round.
public struct PlayerRound: Codable, Hashable, Sendable {
    public var bid: Int
    /// Tricks won; nil while the round is still being played.
    public var tricks: Int?
    public var bonuses: Bonuses
    public var rascal: RascalWager

    public init(bid: Int, tricks: Int? = nil, bonuses: Bonuses = .none, rascal: RascalWager = .none) {
        self.bid = bid
        self.tricks = tricks
        self.bonuses = bonuses
        self.rascal = rascal
    }

    public var madeBid: Bool? {
        tricks.map { $0 == bid }
    }

    /// Points for this round, or nil until the tricks are entered.
    public func score(roundNumber: Int) -> Int? {
        guard let tricks else { return nil }
        if tricks == bid {
            let base = bid == 0 ? 10 * roundNumber : 20 * bid
            return base + bonuses.points + rascal.rawValue
        } else {
            let penalty = bid == 0 ? 10 * roundNumber : 10 * abs(tricks - bid)
            return -penalty - rascal.rawValue
        }
    }
}
