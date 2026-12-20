import SkullTallyCore
import SwiftData
import SwiftUI

/// Finished games, most recent first: who won, when, with whom. Opens to the full result.
struct HistoryView: View {
    /// Starts a new game with these players, in these seats.
    let onReplay: ([String]) -> Void

    @Query(filter: #Predicate<SavedGame> { $0.isFinished },
           sort: \SavedGame.startedAt, order: .reverse)
    private var savedGames: [SavedGame]
    @Environment(\.modelContext) private var context

    var body: some View {
        List {
            ForEach(savedGames) { saved in
                if let game = saved.game {
                    NavigationLink {
                        PastGameView(game: game, onReplay: onReplay)
                    } label: {
                        PastGameRow(game: game)
                    }
                }
            }
            .onDelete { offsets in
                for index in offsets { context.delete(savedGames[index]) }
                try? context.save()
            }
        }
        .overlay {
            if savedGames.isEmpty {
                ContentUnavailableView("Aucune partie terminée", systemImage: "clock.arrow.circlepath",
                                       description: Text("Les parties apparaissent ici une fois la manche 10 jouée."))
            }
        }
        .navigationTitle("Historique")
        .toolbar {
            if !savedGames.isEmpty { EditButton() }
        }
    }
}

private struct PastGameRow: View {
    let game: Game

    var body: some View {
        let standings = game.rankedStandings
        let winners = standings.filter { $0.rank == 1 }
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Image(systemName: "crown.fill")
                    .foregroundStyle(.yellow)
                    .accessibilityHidden(true)
                Text(winners.map(\.player.name).formatted(.list(type: .and)))
                    .font(.headline)
                Spacer()
                Text("\(winners.first?.total ?? 0)")
                    .font(.headline.monospacedDigit())
            }
            Text(game.startedAt.formatted(date: .abbreviated, time: .shortened))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(standings.dropFirst(winners.count).map { "\($0.player.name) \($0.total)" }
                .joined(separator: " · "))
                .font(.footnote)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}

/// One finished game: standings, the chart, the full score table, and a rematch.
private struct PastGameView: View {
    let game: Game
    let onReplay: ([String]) -> Void

    var body: some View {
        List {
            Section {
                ForEach(game.rankedStandings, id: \.player.id) { StandingRow(standing: $0) }
            } header: {
                Text("Classement final")
            }

            ScoreChartSection(game: game)

            Section {
                NavigationLink {
                    ScoreTableView(game: game, editable: false)
                        .navigationTitle("Tableau des scores")
                        .navigationBarTitleDisplayMode(.inline)
                } label: {
                    Label("Tableau des scores", systemImage: "tablecells")
                }
                Button("Rejouer avec ces joueurs", systemImage: "arrow.counterclockwise") {
                    onReplay(game.players.map(\.name))
                }
            }
        }
        .navigationTitle(game.startedAt.formatted(date: .abbreviated, time: .omitted))
        .navigationBarTitleDisplayMode(.inline)
    }
}
