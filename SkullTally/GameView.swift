import SkullTallyCore
import SwiftUI

/// One game: bids for the next round, then the round in progress.
struct GameView: View {
    let game: Game
    let store: GameStore

    @State private var editingBids = false
    @State private var confirmingQuit = false

    var body: some View {
        Group {
            if let round = game.currentRound {
                RoundInProgressView(game: game, round: round) { editingBids = true }
                    .navigationTitle("Manche \(round.number)")
            } else if let number = game.nextRoundNumber {
                BidsView(players: game.players, roundNumber: number) { store.setBids($0) }
                    .id(number)
                    .navigationTitle("Manche \(number)")
            } else {
                ContentUnavailableView("Partie terminée", systemImage: "flag.checkered")
            }
        }
        .subtitle(subtitle)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Quitter", role: .destructive) { confirmingQuit = true }
            }
        }
        .confirmationDialog("Abandonner la partie ?", isPresented: $confirmingQuit, titleVisibility: .visible) {
            Button("Abandonner la partie", role: .destructive) { store.quit() }
        } message: {
            Text("Les scores de cette partie seront perdus.")
        }
        .sheet(isPresented: $editingBids) {
            if let round = game.currentRound {
                NavigationStack {
                    BidsView(players: game.players, roundNumber: round.number,
                             initialBids: round.entries.mapValues(\.bid)) {
                        store.setBids($0)
                        editingBids = false
                    }
                    .navigationTitle("Modifier les paris")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Annuler") { editingBids = false }
                        }
                    }
                }
            }
        }
    }

    private var subtitle: String {
        let number = game.currentRound?.number ?? game.nextRoundNumber ?? Game.roundCount
        return "\(number) carte\(number > 1 ? "s" : "") chacun · sur \(Game.roundCount) manches"
    }
}

/// The round once bids are in. Entering tricks and bonuses comes in step 3.
private struct RoundInProgressView: View {
    let game: Game
    let round: Round
    let onEditBids: () -> Void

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
                Button("Modifier les paris", systemImage: "pencil", action: onEditBids)
                Label("Saisie des plis : à l'étape 3", systemImage: "hammer")
                    .foregroundStyle(.secondary)
            }

            Section("Scores") {
                ForEach(game.standings, id: \.player.id) { row in
                    LabeledContent(row.player.name, value: "\(row.total)")
                        .monospacedDigit()
                }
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
