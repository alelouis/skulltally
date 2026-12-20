import SkullTallyCore
import SwiftUI

/// Bid entry for one round: big − / + buttons, easy to use with the phone on the table.
/// With `onCancel` (changing bids already validated), a Cancel button is shown and
/// changes are never dropped without asking.
struct BidsView: View {
    let players: [Player]
    let roundNumber: Int
    /// Who deals this round, marked in the list.
    let dealer: Player.ID?
    let onConfirm: ([Player.ID: Int]) -> Void
    let onCancel: (() -> Void)?

    private let initialBids: [Player.ID: Int]
    @State private var bids: [Player.ID: Int]
    @State private var confirmingDiscard = false

    init(players: [Player], roundNumber: Int, dealer: Player.ID? = nil, initialBids: [Player.ID: Int] = [:],
         onConfirm: @escaping ([Player.ID: Int]) -> Void, onCancel: (() -> Void)? = nil) {
        self.players = players
        self.roundNumber = roundNumber
        self.dealer = dealer
        self.onConfirm = onConfirm
        self.onCancel = onCancel
        self.initialBids = initialBids
        _bids = State(initialValue: initialBids)
    }

    private var totalBids: Int { bids.values.reduce(0, +) }

    private var hasChanges: Bool {
        players.contains { (bids[$0.id] ?? 0) != (initialBids[$0.id] ?? 0) }
    }

    var body: some View {
        List {
            Section("Paris") {
                ForEach(players) { player in
                    BidRow(name: player.name, isDealer: player.id == dealer,
                           bid: binding(for: player.id), maxBid: roundNumber)
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            ConfirmBar(title: "Valider les paris", isEnabled: true, action: { onConfirm(bids) }) {
                BidTotal(total: totalBids, tricks: roundNumber)
                    .foregroundStyle(.secondary)
            }
        }
        .interactiveDismissDisabled(hasChanges)
        .toolbar {
            if let onCancel {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") {
                        if hasChanges { confirmingDiscard = true } else { onCancel() }
                    }
                    .confirmationDialog("Abandonner les changements ?", isPresented: $confirmingDiscard,
                                        titleVisibility: .visible) {
                        Button("Abandonner les changements", role: .destructive, action: onCancel)
                        Button("Continuer la saisie", role: .cancel) {}
                    }
                }
            }
        }
    }

    private func binding(for id: Player.ID) -> Binding<Int> {
        Binding { bids[id] ?? 0 } set: { bids[id] = $0 }
    }
}

private struct BidRow: View {
    let name: String
    let isDealer: Bool
    @Binding var bid: Int
    let maxBid: Int

    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(.title3)
                    .lineLimit(1)
                if isDealer {
                    Text("\(Image(systemName: "rectangle.stack.fill")) distribue")
                        .font(.caption)
                        .foregroundStyle(.tint)
                        .lineLimit(1)
                        .fixedSize()
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Stepper52(value: $bid, range: 0...maxBid, accessibilityName: "Pari de \(name)")
        }
        .padding(.vertical, 4)
    }
}

/// Bids vs tricks: helps spot a typo, and tells the table whether the round is tight.
struct BidTotal: View {
    let total: Int
    let tricks: Int

    var body: some View {
        let plis = tricks > 1 ? "plis" : "pli"
        let gap: String = switch total {
        case ..<tricks: "\(tricks - total) en dessous"
        case tricks: "pile poil"
        default: "\(total - tricks) au-dessus"
        }
        Text("Total des paris : \(total) pour \(tricks) \(plis) · \(gap)")
            .font(.subheadline.monospacedDigit())
    }
}

#Preview {
    NavigationStack {
        BidsView(players: [Player(name: "Anne"), Player(name: "Bart"), Player(name: "Cléo")],
                 roundNumber: 3) { _ in }
            .navigationTitle("Manche 3")
    }
}
