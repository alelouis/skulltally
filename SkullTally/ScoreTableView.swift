import SkullTallyCore
import SwiftUI

/// Every round's score for every player, with bid / tricks, and the totals.
/// A played round can be tapped to fix it (pushes an `Int`, the round number).
struct ScoreTableView: View {
    let game: Game

    private let columnWidth: CGFloat = 72

    var body: some View {
        ScrollView([.horizontal, .vertical]) {
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    Text("Manche")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                        .frame(width: 56, alignment: .leading)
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
                    NavigationLink(value: number) {
                        HStack(spacing: 0) {
                            Text("\(number)")
                                .font(.headline.monospacedDigit())
                                .foregroundStyle(.secondary)
                                .frame(width: 56, alignment: .leading)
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
                    .buttonStyle(.plain)
                    .disabled(round == nil)
                }

                Divider()

                HStack(spacing: 0) {
                    Text("Total")
                        .font(.headline)
                        .frame(width: 56, alignment: .leading)
                    ForEach(game.players) { player in
                        let total = game.total(for: player.id)
                        Text("\(total)")
                            .font(.title3.bold().monospacedDigit())
                            .foregroundStyle(isLeader(player) ? Color.accentColor : .primary)
                            .frame(width: columnWidth)
                    }
                }
                .padding(.vertical, 12)
                .padding(.horizontal, 4)
            }
            .padding(.horizontal, 4)

            if game.rounds.contains(where: \.isComplete) {
                Text("Touchez une manche jouée pour la corriger.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding()
            }
        }
    }

    private func isLeader(_ player: Player) -> Bool {
        game.rounds.contains(where: \.isComplete) && game.standings.first?.total == game.total(for: player.id)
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
                Text("\(entry.bid) / \(tricks)")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Pari \(entry.bid), \(tricks) plis, \(score) points")
        } else {
            Text("–")
                .foregroundStyle(.tertiary)
                .frame(height: 38)
        }
    }
}
