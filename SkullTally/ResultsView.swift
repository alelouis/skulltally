import SkullTallyCore
import SwiftUI

/// Tricks won and bonuses for each player, once the round is played.
/// Tricks start at each player's bid: usually only the ones who missed need changing.
/// With `editsBids`, bids can be changed too: that's for fixing a round already played.
struct ResultsView: View {
    let players: [Player]
    let editsBids: Bool
    let confirmTitle: LocalizedStringKey
    let onConfirm: (Round) -> Void

    @State private var round: Round

    init(players: [Player], round: Round, editsBids: Bool = false,
         confirmTitle: LocalizedStringKey = "Valider la manche",
         onConfirm: @escaping (Round) -> Void) {
        self.players = players
        self.editsBids = editsBids
        self.confirmTitle = confirmTitle
        self.onConfirm = onConfirm
        var round = round
        for (id, entry) in round.entries where entry.tricks == nil {
            round.entries[id]?.tricks = entry.bid
        }
        _round = State(initialValue: round)
    }

    var body: some View {
        List {
            ForEach(players) { player in
                PlayerResultSection(name: player.name, roundNumber: round.number, editsBids: editsBids,
                                    entry: entryBinding(for: player.id))
            }

            Section {
                Toggle("Le Kraken a détruit un pli", isOn: krakenBinding)
            } footer: {
                if let message = issueMessage {
                    Label(message, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                        .font(.subheadline)
                }
            }

            Section {
                Button {
                    onConfirm(round)
                } label: {
                    Text(confirmTitle)
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(issueMessage != nil)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
        }
    }

    private var issueMessage: String? {
        for issue in round.issues {
            if case let .trickTotal(taken, expected) = issue {
                return "\(taken) pli\(taken > 1 ? "s" : "") saisi\(taken > 1 ? "s" : ""), "
                    + "il en faut \(expected)."
            }
        }
        return round.issues.isEmpty ? nil : "Un nombre de plis est hors limites."
    }

    private func entryBinding(for id: Player.ID) -> Binding<PlayerRound> {
        Binding { round.entries[id] ?? PlayerRound(bid: 0, tricks: 0) } set: { round.entries[id] = $0 }
    }

    private var krakenBinding: Binding<Bool> {
        Binding { round.krakenTricks > 0 } set: { round.krakenTricks = $0 ? 1 : 0 }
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

            FlowLayout(spacing: 8) {
                counter("14 couleur", \.bonuses.colored14s, max: 3, points: 10)
                toggle("14 noir", \.bonuses.black14, points: 20)
                counter("Sirène prise par pirate", \.bonuses.mermaidsByPirate, max: 2, points: 20)
                counter("Pirate pris par Skull King", \.bonuses.piratesBySkullKing, max: 5, points: 30)
                toggle("Skull King pris par sirène", \.bonuses.skullKingByMermaid, points: 40)
                counter("Butin", \.bonuses.lootAlliances, max: 2, points: 20)
                rascal
            }
            .padding(.vertical, 6)
            .opacity(entry.madeBid == true ? 1 : 0.45)
        } header: {
            HStack(alignment: .firstTextBaseline) {
                Text(name).font(.headline).foregroundStyle(.primary)
                Text("pari \(entry.bid)")
                Spacer()
                PointsText(points: entry.score(roundNumber: roundNumber) ?? 0)
                    .font(.title3.bold())
                    .contentTransition(.numericText())
                    .animation(.snappy, value: entry)
            }
            .textCase(nil)
        } footer: {
            if entry.madeBid == false, entry.bonuses != .none || entry.rascal != .none {
                Text("Pari raté : les bonus ne comptent pas.")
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
        return CycleChip(label: label, isOn: count > 0) {
            entry[keyPath: path] = count >= max ? 0 : count + 1
        }
    }

    private func toggle(_ title: String, _ path: WritableKeyPath<PlayerRound, Bool>, points: Int) -> CycleChip {
        let isOn = entry[keyPath: path]
        return CycleChip(label: isOn ? "\(title) +\(points)" : title, isOn: isOn) {
            entry[keyPath: path].toggle()
        }
    }

    private var rascal: CycleChip {
        let wager = entry.rascal
        return CycleChip(label: wager == .none ? "Pari du Rascal" : "Rascal ±\(wager.rawValue)",
                         isOn: wager != .none) {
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
