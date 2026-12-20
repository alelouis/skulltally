import SkullTallyCore
import SwiftUI

/// One game: bids for the next round, then the round in progress, then its results.
struct GameView: View {
    let game: Game
    let store: GameStore

    @State private var sheet: Sheet?
    @State private var confirmingQuit = false

    private enum Sheet: Identifiable {
        case editBids, results, table
        var id: Self { self }
    }

    var body: some View {
        Group {
            if let round = game.currentRound {
                RoundInProgressView(game: game, round: round,
                                    onEditBids: { sheet = .editBids },
                                    onEnterResults: { sheet = .results })
                    .navigationTitle("Manche \(round.number)")
            } else if let number = game.nextRoundNumber {
                BidsView(players: game.players, roundNumber: number) { store.setBids($0) }
                    .id(number)
                    .navigationTitle("Manche \(number)")
            } else {
                FinalView(game: game, onShowTable: { sheet = .table }, onNewGame: store.quit)
                    .navigationTitle("Partie terminée")
            }
        }
        .subtitle(subtitle)
        .toolbar {
            if !game.isFinished {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Quitter", role: .destructive) { confirmingQuit = true }
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Tableau des scores", systemImage: "tablecells") { sheet = .table }
                    .disabled(!game.rounds.contains(where: \.isComplete))
            }
        }
        .confirmationDialog("Abandonner la partie ?", isPresented: $confirmingQuit, titleVisibility: .visible) {
            Button("Abandonner la partie", role: .destructive) { store.quit() }
        } message: {
            Text("Les scores de cette partie seront perdus.")
        }
        .sheet(item: $sheet) { sheet in
            NavigationStack {
                content(for: sheet)
                    .navigationBarTitleDisplayMode(.inline)
            }
        }
    }

    @ViewBuilder private func content(for sheet: Sheet) -> some View {
        switch sheet {
        case .editBids:
            if let round = game.currentRound {
                BidsView(players: game.players, roundNumber: round.number,
                         initialBids: round.entries.mapValues(\.bid)) {
                    store.setBids($0)
                    self.sheet = nil
                }
                .navigationTitle("Modifier les paris")
                .toolbar { cancelButton }
            }
        case .results:
            if let round = game.currentRound {
                ResultsView(players: game.players, round: round) {
                    store.saveResults($0)
                    self.sheet = nil
                }
                .navigationTitle("Résultats de la manche \(round.number)")
                .toolbar { cancelButton }
            }
        case .table:
            ScoreTableView(game: game)
                .navigationTitle("Tableau des scores")
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("OK") { self.sheet = nil }
                    }
                }
        }
    }

    private var cancelButton: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Annuler") { sheet = nil }
        }
    }

    private var subtitle: String {
        guard let number = game.currentRound?.number ?? game.nextRoundNumber else {
            return "\(game.players.count) joueurs · \(Game.roundCount) manches"
        }
        return "\(number) carte\(number > 1 ? "s" : "") chacun · sur \(Game.roundCount) manches"
    }
}

/// The round once bids are in, until its results are entered.
private struct RoundInProgressView: View {
    let game: Game
    let round: Round
    let onEditBids: () -> Void
    let onEnterResults: () -> Void

    var body: some View {
        List {
            Section {
                ForEach(game.players) { player in
                    LabeledContent(player.name) {
                        Text("\(round.entries[player.id]?.bid ?? 0)")
                            .font(.title2.bold().monospacedDigit())
                            .foregroundStyle(.primary)
                    }
                }
            } header: {
                Text("Paris")
            } footer: {
                BidTotal(total: round.entries.values.reduce(0) { $0 + $1.bid }, tricks: round.number)
            }

            Section {
                Button {
                    onEnterResults()
                } label: {
                    Text("Saisir les résultats")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }

            Section {
                Button("Modifier les paris", systemImage: "pencil", action: onEditBids)
            }

            StandingsSection(game: game)
        }
    }
}

/// Totals, best first.
struct StandingsSection: View {
    let game: Game

    var body: some View {
        Section("Classement") {
            ForEach(Array(game.standings.enumerated()), id: \.element.player.id) { index, row in
                HStack {
                    Text("\(index + 1)")
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .frame(width: 24)
                    Text(row.player.name)
                    Spacer()
                    Text("\(row.total)")
                        .font(.headline.monospacedDigit())
                }
            }
        }
    }
}

/// After round 10. Celebrations and replays come in step 4.
private struct FinalView: View {
    let game: Game
    let onShowTable: () -> Void
    let onNewGame: () -> Void

    var body: some View {
        List {
            if let winner = game.standings.first {
                Section {
                    VStack(spacing: 8) {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 44))
                            .foregroundStyle(.yellow)
                        Text(winner.player.name)
                            .font(.largeTitle.bold())
                        Text("\(winner.total) points")
                            .font(.title3.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                }
            }

            StandingsSection(game: game)

            Section {
                Button("Voir le tableau des scores", systemImage: "tablecells", action: onShowTable)
                Button("Nouvelle partie", systemImage: "arrow.counterclockwise", action: onNewGame)
            }
        }
    }
}

private extension View {
    /// Navigation subtitle where the system has one (iOS 26), nothing before.
    @ViewBuilder func subtitle(_ text: String) -> some View {
        if #available(iOS 26, *) {
            navigationSubtitle(text)
        } else {
            self
        }
    }
}
