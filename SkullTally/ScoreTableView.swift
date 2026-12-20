import SkullTallyCore
import SwiftUI

/// Every round's score for every player, with bid / tricks, and the totals.
/// When `editable`, a played round can be tapped to fix it (pushes an `Int`, the round number).
/// At accessibility text sizes a grid no longer fits: the rounds become a list instead.
struct ScoreTableView: View {
    let game: Game
    var editable = true

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                ScoreList(game: game, editable: editable)
            } else {
                ScoreGrid(game: game, editable: editable)
            }
        }
    }
}

private struct ScoreGrid: View {
    let game: Game
    let editable: Bool

    // widths follow the text size, so scores never wrap
    @ScaledMetric(relativeTo: .body) private var columnWidth: CGFloat = 72
    @ScaledMetric(relativeTo: .headline) private var roundColumnWidth: CGFloat = 56

    var body: some View {
        ScrollView([.horizontal, .vertical]) {
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    Text("Manche")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .frame(width: roundColumnWidth, alignment: .leading)
                    ForEach(game.players) { player in
                        Text(player.name)
                            .font(.subheadline.bold())
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .frame(width: columnWidth)
                    }
                }
                .padding(.vertical, 10)
                .padding(.horizontal, 4)

                Divider()

                ForEach(1...Game.roundCount, id: \.self) { number in
                    let round = game.rounds.first { $0.number == number && $0.isComplete }
                    EditLink(number: number, enabled: editable && round != nil) {
                        HStack(spacing: 0) {
                            Text("\(number)")
                                .font(.headline.monospacedDigit())
                                .foregroundStyle(.secondary)
                                .frame(width: roundColumnWidth, alignment: .leading)
                            ForEach(game.players) { player in
                                ScoreCell(entry: round?.entries[player.id], roundNumber: number)
                                    .frame(width: columnWidth)
                            }
                        }
                        .padding(.vertical, 6)
                        .padding(.horizontal, 4)
                        .background(number.isMultiple(of: 2) ? Color(.secondarySystemFill).opacity(0.5) : .clear,
                                    in: .rect(cornerRadius: 8))
                    }
                }

                Divider()

                HStack(spacing: 0) {
                    Text("Total")
                        .font(.headline)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .frame(width: roundColumnWidth, alignment: .leading)
                    ForEach(game.players) { player in
                        Text("\(game.total(for: player.id))")
                            .font(.title3.bold().monospacedDigit())
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                            .foregroundStyle(game.isLeader(player) ? Color.accentColor : .primary)
                            .frame(width: columnWidth)
                    }
                }
                .padding(.vertical, 12)
                .padding(.horizontal, 4)
            }
            .padding(.horizontal, 4)
        }
        .safeAreaInset(edge: .bottom) {
            if editable, game.rounds.contains(where: \.isComplete) {
                Text("Touchez une manche jouée pour la corriger.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.bar)
            }
        }
    }
}

/// The same scores as a list of rounds, for accessibility text sizes.
private struct ScoreList: View {
    let game: Game
    let editable: Bool

    var body: some View {
        List {
            Section("Total") {
                ForEach(game.standings, id: \.player.id) { row in
                    HStack {
                        Text(row.player.name)
                        Spacer()
                        Text("\(row.total)")
                            .bold()
                            .monospacedDigit()
                            .foregroundStyle(game.isLeader(row.player) ? Color.accentColor : .primary)
                    }
                }
            }

            ForEach(game.rounds.filter(\.isComplete), id: \.number) { round in
                Section {
                    ForEach(game.players) { player in
                        if let entry = round.entries[player.id], let score = entry.score(roundNumber: round.number),
                           let tricks = entry.tricks {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(player.name)
                                    Spacer()
                                    PointsText(points: score).bold()
                                }
                                Text("Pari \(entry.bid) · \(tricks) pli\(tricks > 1 ? "s" : "")")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                    if editable {
                        NavigationLink("Corriger la manche \(round.number)", value: round.number)
                    }
                } header: {
                    Text("Manche \(round.number)")
                }
            }
        }
    }
}

/// A round's row: a link to fix it when that's allowed, the plain row otherwise.
private struct EditLink<Label: View>: View {
    let number: Int
    let enabled: Bool
    @ViewBuilder let label: Label

    var body: some View {
        if enabled {
            NavigationLink(value: number) { label }
                .buttonStyle(.plain)
        } else {
            label
        }
    }
}

private struct ScoreCell: View {
    let entry: PlayerRound?
    let roundNumber: Int

    var body: some View {
        if let entry, let score = entry.score(roundNumber: roundNumber), let tricks = entry.tricks {
            VStack(spacing: 2) {
                PointsText(points: score)
                    .font(.body.bold())
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text("\(entry.bid) / \(tricks)")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Pari \(entry.bid), \(tricks) plis, \(score) points")
        } else {
            Text("–")
                .foregroundStyle(.tertiary)
                .frame(minHeight: 38)
        }
    }
}

extension Game {
    /// Whether this player has the best total (ties included), once a round has been played.
    func isLeader(_ player: Player) -> Bool {
        rounds.contains(where: \.isComplete) && standings.first?.total == total(for: player.id)
    }
}
