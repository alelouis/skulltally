import SkullTallyCore
import SwiftUI

/// Bid entry for one round: big − / + buttons, easy to use with the phone on the table.
struct BidsView: View {
    let players: [Player]
    let roundNumber: Int
    let onConfirm: ([Player.ID: Int]) -> Void

    @State private var bids: [Player.ID: Int]

    init(players: [Player], roundNumber: Int, initialBids: [Player.ID: Int] = [:],
         onConfirm: @escaping ([Player.ID: Int]) -> Void) {
        self.players = players
        self.roundNumber = roundNumber
        self.onConfirm = onConfirm
        _bids = State(initialValue: initialBids)
    }

    private var totalBids: Int { bids.values.reduce(0, +) }

    var body: some View {
        List {
            Section {
                ForEach(players) { player in
                    BidRow(name: player.name, bid: binding(for: player.id), maxBid: roundNumber)
                }
            } header: {
                Text("Paris")
            } footer: {
                BidTotal(total: totalBids, tricks: roundNumber)
            }

            Section {
                Button {
                    onConfirm(bids)
                } label: {
                    Text("Valider les paris")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
        }
    }

    private func binding(for id: Player.ID) -> Binding<Int> {
        Binding { bids[id] ?? 0 } set: { bids[id] = $0 }
    }
}

private struct BidRow: View {
    let name: String
    @Binding var bid: Int
    let maxBid: Int

    var body: some View {
        HStack(spacing: 16) {
            Text(name)
                .font(.title3)
                .lineLimit(1)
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
