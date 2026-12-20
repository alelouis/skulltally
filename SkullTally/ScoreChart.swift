import Charts
import SkullTallyCore
import SwiftUI

/// Each player's running total after every round played, one line per player, from 0 before
/// round 1. Each seat keeps its color across the app (see `Color.seat(_:)`).
struct ScoreChart: View {
    let game: Game

    private struct Point: Identifiable {
        let player: String
        let round: Int
        let total: Int
        var id: String { "\(player)-\(round)" }
    }

    private var points: [Point] {
        game.players.flatMap { player in
            ([0] + game.runningTotals(for: player.id)).enumerated().map {
                Point(player: player.name, round: $0.offset, total: $0.element)
            }
        }
    }

    var body: some View {
        Chart(points) { point in
            LineMark(x: .value("Manche", point.round), y: .value("Points", point.total))
                .foregroundStyle(by: .value("Joueur", point.player))
                .interpolationMethod(.monotone)
                .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
            PointMark(x: .value("Manche", point.round), y: .value("Points", point.total))
                .foregroundStyle(by: .value("Joueur", point.player))
                .symbolSize(point.round == 0 ? 0 : 24)
        }
        .chartForegroundStyleScale(domain: game.players.map(\.name),
                                   range: game.players.indices.map(Color.seat))
        // room on the right so the "10" label isn't clipped
        .chartXScale(domain: 0...Game.roundCount, range: .plotDimension(endPadding: 10))
        .chartXAxis {
            AxisMarks(preset: .aligned, values: Array(1...Game.roundCount)) { _ in
                AxisGridLine()
                AxisValueLabel()
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading)
        }
        .chartLegend(position: .bottom, alignment: .leading, spacing: 12)
        .chartXAxisLabel("Manche", alignment: .center)
        .frame(height: 240)
        .accessibilityLabel("Évolution des scores")
    }
}

/// The chart as a list section, once a round has been played.
struct ScoreChartSection: View {
    let game: Game

    var body: some View {
        if game.rounds.contains(where: \.isComplete) {
            Section("Évolution") {
                ScoreChart(game: game)
                    .padding(.vertical, 8)
            }
        }
    }
}
