import SkullTallyCore
import SwiftUI

/// Tricks won and bonuses for each player, once the round is played.
/// Tricks start at each player's bid: usually only the ones who missed need changing.
/// With `editsBids`, bids can be changed too: that's for fixing a round already played.
/// With `onCancel`, a Cancel button is shown; changes are never dropped without asking.
struct ResultsView: View {
    let players: [Player]
    let editsBids: Bool
    let confirmTitle: LocalizedStringKey
    let onConfirm: (Round) -> Void
    let onCancel: (() -> Void)?

    private let initialRound: Round
    @State private var round: Round
    @State private var confirmingDiscard = false

    init(players: [Player], round: Round, editsBids: Bool = false,
         confirmTitle: LocalizedStringKey = "Valider la manche",
         onConfirm: @escaping (Round) -> Void, onCancel: (() -> Void)? = nil) {
        self.players = players
        self.editsBids = editsBids
        self.confirmTitle = confirmTitle
        self.onConfirm = onConfirm
        self.onCancel = onCancel
        var round = round
        for (id, entry) in round.entries where entry.tricks == nil {
            round.entries[id]?.tricks = entry.bid
        }
        initialRound = round
        _round = State(initialValue: round)
    }

    private var hasChanges: Bool { round != initialRound }

    var body: some View {
        List {
            ForEach(players) { player in
                PlayerResultSection(name: player.name, roundNumber: round.number, editsBids: editsBids,
                                    entry: entryBinding(for: player.id))
            }

            Section {
                Toggle("Le Kraken a détruit un pli", isOn: krakenBinding)
            }
        }
        .safeAreaInset(edge: .bottom) {
            ConfirmBar(title: confirmTitle, isEnabled: round.issues.isEmpty, action: { onConfirm(round) }) {
                TrickCount(round: round)
            }
        }
        .interactiveDismissDisabled(hasChanges)
        .toolbar {
            if let onCancel {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") {
                        if hasChanges { confirmingDiscard = true } else { onCancel() }
                    }
                    .confirmationDialog("Abandonner la saisie ?", isPresented: $confirmingDiscard,
                                        titleVisibility: .visible) {
                        Button("Abandonner la saisie", role: .destructive, action: onCancel)
                        Button("Continuer la saisie", role: .cancel) {}
                    }
                }
            }
        }
        .navigationBarBackButtonHidden(onCancel != nil)
    }

    private func entryBinding(for id: Player.ID) -> Binding<PlayerRound> {
        Binding { round.entries[id] ?? PlayerRound(bid: 0, tricks: 0) } set: { round.entries[id] = $0 }
    }

    private var krakenBinding: Binding<Bool> {
        Binding { round.krakenTricks > 0 } set: { round.krakenTricks = $0 ? 1 : 0 }
    }
}

/// Tricks entered against tricks played, always in sight: the round can't be saved until they match.
private struct TrickCount: View {
    let round: Round

    var body: some View {
        let taken = round.entries.values.reduce(0) { $0 + ($1.tricks ?? 0) }
        let expected = round.number - round.krakenTricks
        let outOfRange = round.issues.contains { if case .trickTotal = $0 { false } else { true } }
        HStack(spacing: 6) {
            if outOfRange {
                Label("Un nombre de plis est hors limites", systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(.red)
            } else if taken == expected {
                Label("Plis : \(taken) / \(expected)", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.secondary)
            } else {
                Label("Plis : \(taken) / \(expected) · \(taken < expected ? "il en manque \(expected - taken)" : "\(taken - expected) de trop")",
                      systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(.red)
            }
        }
        .font(.subheadline.weight(.medium).monospacedDigit())
        .contentTransition(.numericText())
        .animation(.snappy, value: taken)
    }
}

/// Tricks taken / tricks bid, green with a check when they match, red otherwise.
private struct BidTally: View {
    let tricks: Int
    let bid: Int

    var body: some View {
        let made = tricks == bid
        Label {
            Text("\(tricks) / \(bid)")
                .monospacedDigit()
                .contentTransition(.numericText())
                .animation(.snappy, value: tricks)
        } icon: {
            Image(systemName: made ? "checkmark.circle.fill" : "xmark.circle.fill")
        }
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(made ? Color.gain : Color.loss)
        .labelStyle(.titleAndIcon)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(tricks) pli\(tricks > 1 ? "s" : "") réalisé\(tricks > 1 ? "s" : "") sur \(bid) annoncé\(bid > 1 ? "s" : "")")
    }
}

private struct PlayerResultSection: View {
    let name: String
    let roundNumber: Int
    let editsBids: Bool
    @Binding var entry: PlayerRound

    var body: some View {
        Section {
            if editsBids {
                HStack {
                    Text("Pari")
                        .font(.title3)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Stepper52(value: $entry.bid, range: 0...roundNumber, accessibilityName: "Pari de \(name)")
                }
                .padding(.vertical, 4)
            }

            HStack {
                Text("Plis")
                    .font(.title3)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Stepper52(value: tricksBinding, range: 0...roundNumber, accessibilityName: "Plis de \(name)")
            }
            .padding(.vertical, 4)

            // a missed bid earns no bonus: only the Rascal wager still counts (it's lost)
            FlowLayout(spacing: 8) {
                if entry.madeBid == true {
                    counter("14 couleur", \.bonuses.colored14s, max: 3, points: 10)
                    toggle("14 noir", \.bonuses.black14, points: 20)
                    counter("Sirène prise par pirate", \.bonuses.mermaidsByPirate, max: 2, points: 20)
                    counter("Pirate pris par Skull King", \.bonuses.piratesBySkullKing, max: 5, points: 30)
                    toggle("Skull King pris par sirène", \.bonuses.skullKingByMermaid, points: 40)
                    counter("Butin", \.bonuses.lootAlliances, max: 2, points: 20)
                }
                rascal
            }
            .padding(.vertical, 6)
        } header: {
            HStack(alignment: .firstTextBaseline) {
                Text(name).font(.headline).foregroundStyle(.primary)
                BidTally(tricks: entry.tricks ?? 0, bid: entry.bid)
                Spacer()
                PointsText(points: entry.score(roundNumber: roundNumber) ?? 0)
                    .font(.title3.bold())
                    .contentTransition(.numericText())
                    .animation(.snappy, value: entry)
            }
            .textCase(nil)
        } footer: {
            if entry.madeBid == false {
                Text(entry.rascal == .none
                     ? "Pari raté : pas de bonus."
                     : "Pari raté : pas de bonus, et la mise du Rascal est perdue.")
            }
        }
    }

    private var tricksBinding: Binding<Int> {
        Binding { entry.tricks ?? 0 } set: { entry.tricks = $0 }
    }

    private func counter(_ title: String, _ path: WritableKeyPath<PlayerRound, Int>,
                         max: Int, points: Int) -> CycleChip {
        let count = entry[keyPath: path]
        let label = switch count {
        case 0: title
        case 1: "\(title) +\(points)"
        default: "\(title) ×\(count) +\(count * points)"
        }
        return CycleChip(label: label, isOn: count > 0,
                         hint: "Touchez pour en ajouter un. Revient à zéro après \(max).") {
            entry[keyPath: path] = count >= max ? 0 : count + 1
        }
    }

    private func toggle(_ title: String, _ path: WritableKeyPath<PlayerRound, Bool>, points: Int) -> CycleChip {
        let isOn = entry[keyPath: path]
        return CycleChip(label: isOn ? "\(title) +\(points)" : title, isOn: isOn,
                         hint: "Touchez pour cocher ou décocher.") {
            entry[keyPath: path].toggle()
        }
    }

    private var rascal: CycleChip {
        let wager = entry.rascal
        return CycleChip(label: wager == .none ? "Pari du Rascal" : "Rascal ±\(wager.rawValue)",
                         isOn: wager != .none,
                         hint: "Touchez pour changer la mise : 0, 10 ou 20.") {
            let all = RascalWager.allCases
            entry.rascal = all[(all.firstIndex(of: wager)! + 1) % all.count]
        }
    }
}

#Preview {
    let players = [Player(name: "Anne"), Player(name: "Bart"), Player(name: "Cléo")]
    let round = Round(number: 4, entries: [
        players[0].id: PlayerRound(bid: 2),
        players[1].id: PlayerRound(bid: 0),
        players[2].id: PlayerRound(bid: 1),
    ])
    NavigationStack {
        ResultsView(players: players, round: round) { _ in }
            .navigationTitle("Résultats")
    }
}
