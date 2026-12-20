import SkullTallyCore
import SwiftUI

/// One game: bids for the next round, then the round in progress, then its results.
struct GameView: View {
    let game: Game
    let store: GameStore

    @State private var sheet: Sheet?
    @State private var confirmingQuit = false

    private enum Sheet: Identifiable {
        case editBids, results, table, rules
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
                BidsView(players: game.players, roundNumber: number,
                         dealer: game.dealer(forRound: number)?.id) { store.setBids($0) }
                    .id(number)
                    .navigationTitle("Manche \(number)")
            } else {
                FinalView(game: game, onShowTable: { sheet = .table }, onRematch: store.rematch,
                          onNewGame: store.close)
                    .navigationTitle("Partie terminée")
            }
        }
        .subtitle(subtitle)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Tableau des scores", systemImage: "tablecells") { sheet = .table }
                    .disabled(!game.rounds.contains(where: \.isComplete))
            }
            // the rules, and a rare, destructive action: tucked in a menu rather than in plain sight
            ToolbarItem(placement: .topBarTrailing) {
                Menu("Plus d'actions", systemImage: "ellipsis") {
                    Button("Règles", systemImage: "book") { sheet = .rules }
                    if !game.isFinished {
                        Button("Abandonner la partie", systemImage: "trash", role: .destructive) {
                            confirmingQuit = true
                        }
                    }
                }
            }
        }
        .confirmationDialog("Abandonner la partie ?", isPresented: $confirmingQuit, titleVisibility: .visible) {
            Button("Abandonner la partie", role: .destructive) { store.abandon() }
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
                         dealer: game.dealer(forRound: round.number)?.id,
                         initialBids: round.entries.mapValues(\.bid),
                         onConfirm: {
                             store.setBids($0)
                             self.sheet = nil
                         },
                         onCancel: { self.sheet = nil })
                .navigationTitle("Modifier les paris")
            }
        case .results:
            if let round = game.currentRound {
                ResultsView(players: game.players, round: round,
                            onConfirm: {
                                store.saveResults($0)
                                self.sheet = nil
                            },
                            onCancel: { self.sheet = nil })
                .navigationTitle("Résultats")
            }
        case .table:
            ScoreTableView(game: game)
                .navigationTitle("Tableau des scores")
                .navigationDestination(for: Int.self) { number in
                    EditRoundView(game: game, number: number, store: store)
                }
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("OK") { self.sheet = nil }
                    }
                }
        case .rules:
            RulesView()
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("OK") { self.sheet = nil }
                    }
                }
        }
    }

    private var subtitle: String {
        guard let number = game.currentRound?.number ?? game.nextRoundNumber else {
            return "\(game.players.count) joueurs · \(Game.roundCount) manches"
        }
        let cards = "\(number) carte\(number > 1 ? "s" : "") chacun"
        guard let dealer = game.dealer(forRound: number) else { return cards }
        return "\(cards) · \(dealer.name) distribue"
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
            ScoreChartSection(game: game)
        }
    }
}

/// Totals, best first; equal totals share a place.
struct StandingsSection: View {
    let game: Game

    var body: some View {
        Section("Classement") {
            ForEach(game.rankedStandings, id: \.player.id) { StandingRow(standing: $0) }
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

/// Fixing a round already played, from the score table.
private struct EditRoundView: View {
    let game: Game
    let number: Int
    let store: GameStore

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        if let round = game.rounds.first(where: { $0.number == number }) {
            ResultsView(players: game.players, round: round, editsBids: true,
                        confirmTitle: "Enregistrer la correction",
                        onConfirm: {
                            store.replaceRound($0)
                            dismiss()
                        },
                        onCancel: { dismiss() })
            .navigationTitle("Manche \(number)")
        }
    }
}
