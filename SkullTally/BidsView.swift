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
            StepButton(systemImage: "minus", label: "Moins") { bid -= 1 }
                .disabled(bid <= 0)
            Text("\(bid)")
                .font(.largeTitle.bold().monospacedDigit())
                .frame(minWidth: 44)
                .contentTransition(.numericText(value: Double(bid)))
                .accessibilityLabel("Pari de \(name) : \(bid)")
            StepButton(systemImage: "plus", label: "Plus") { bid += 1 }
                .disabled(bid >= maxBid)
        }
        .padding(.vertical, 4)
        .animation(.snappy, value: bid)
        .sensoryFeedback(.selection, trigger: bid)
    }
}

private struct StepButton: View {
    let systemImage: String
    let label: LocalizedStringKey
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.title2.bold())
                .frame(width: 52, height: 52)
        }
        .buttonStyle(.bordered)
        .buttonBorderShape(.circle)
        .accessibilityLabel(label)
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
