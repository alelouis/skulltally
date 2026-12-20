import SkullTallyCore
import SwiftUI

/// After round 10: podium for places 1 to 3, confetti, then everyone else.
/// Players with equal totals share a place: they stand on the same step.
/// With Reduce Motion on, the podium is shown already risen and there's no confetti.
struct FinalView: View {
    let game: Game
    let onShowTable: () -> Void
    let onRematch: () -> Void
    let onNewGame: () -> Void

    @State private var risen = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let standings = game.rankedStandings
        let others = standings.filter { $0.rank > 3 }
        List {
            Section {
                Podium(standings: standings.filter { $0.rank <= 3 }, risen: risen)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
            }

            if !others.isEmpty {
                Section("Les autres") {
                    ForEach(others, id: \.player.id) { StandingRow(standing: $0) }
                }
            }

            Section {
                Button(action: onRematch) {
                    Text("Rejouer avec les mêmes joueurs")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }

            Section {
                Button("Voir le tableau des scores", systemImage: "tablecells", action: onShowTable)
                Button("Nouvelle partie, autres joueurs", systemImage: "person.badge.plus", action: onNewGame)
            }

            ScoreChartSection(game: game)
        }
        .overlay {
            if !reduceMotion {
                Confetti().allowsHitTesting(false).ignoresSafeArea().accessibilityHidden(true)
            }
        }
        .sensoryFeedback(.success, trigger: risen)
        .onAppear {
            if reduceMotion {
                risen = true
            } else {
                withAnimation(.spring(duration: 0.9, bounce: 0.35).delay(0.2)) { risen = true }
            }
        }
    }
}

/// Steps for places 2, 1 and 3 (those that exist), side by side, rising from the floor.
private struct Podium: View {
    let standings: [Standing]
    let risen: Bool

    var body: some View {
        let places = Dictionary(grouping: standings, by: \.rank)
        HStack(alignment: .bottom, spacing: 10) {
            ForEach([2, 1, 3].filter { places[$0] != nil }, id: \.self) { rank in
                PodiumStep(rank: rank, standings: places[rank]!, risen: risen)
            }
        }
        .padding(.horizontal)
    }
}

private struct PodiumStep: View {
    let rank: Int
    let standings: [Standing]
    let risen: Bool

    private var height: CGFloat { [1: 150, 2: 110, 3: 80][rank] ?? 80 }
    private var color: Color { [1: Color.yellow, 2: Color(white: 0.72), 3: Color.orange][rank] ?? .orange }

    var body: some View {
        VStack(spacing: 6) {
            if rank == 1 {
                Image(systemName: "crown.fill")
                    .font(.system(size: 34))
                    .foregroundStyle(.yellow)
                    .scaleEffect(risen ? 1 : 0.2)
                    .opacity(risen ? 1 : 0)
            }
            ForEach(standings, id: \.player.id) { standing in
                Text(standing.player.name)
                    .font(rank == 1 ? .title2.bold() : .headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            Text(standings.count > 1 ? "\(standings[0].total) · ex æquo" : "\(standings[0].total)")
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            RoundedRectangle(cornerRadius: 12)
                .fill(color.gradient)
                .frame(height: risen ? height : 8)
                .overlay(alignment: .top) {
                    Text("\(rank)")
                        .font(.largeTitle.bold())
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.35), radius: 2)
                        .padding(.top, 8)
                        .opacity(risen ? 1 : 0)
                }
        }
        .frame(maxWidth: 110)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        let names = ListFormatter.localizedString(byJoining: standings.map(\.player.name))
        let place = rank == 1 ? "1re place" : "\(rank)e place"
        return "\(place)\(standings.count > 1 ? " ex æquo" : "") : \(names), \(standings[0].total) points"
    }
}

/// One line of the standings: place (shared by ties), name, total.
struct StandingRow: View {
    let standing: Standing

    var body: some View {
        HStack {
            Text("\(standing.rank)")
                .font(.headline.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(minWidth: 24)
            Text(standing.player.name)
            Spacer()
            Text("\(standing.total)").font(.headline.monospacedDigit())
        }
        .accessibilityElement(children: .combine)
    }
}

/// A few seconds of confetti falling from the top of the screen.
private struct Confetti: View {
    private struct Piece {
        let x: Double, delay: Double, speed: Double, spin: Double, size: Double, color: Color
    }

    private static let duration = 4.0
    private let pieces: [Piece] = (0..<90).map { _ in
        Piece(x: .random(in: 0...1), delay: .random(in: 0...1.2), speed: .random(in: 0.5...0.9),
              spin: .random(in: -6...6), size: .random(in: 6...11),
              color: [.red, .yellow, .blue, .green, .orange, .purple].randomElement()!)
    }
    @State private var start = Date.now

    var body: some View {
        TimelineView(.animation(paused: Date.now.timeIntervalSince(start) > Self.duration + 1.5)) { timeline in
            Canvas { context, size in
                let elapsed = timeline.date.timeIntervalSince(start)
                for piece in pieces {
                    let t = elapsed - piece.delay
                    guard t > 0 else { continue }
                    let y = -20 + t * piece.speed * size.height / 2
                    guard y < size.height + 20 else { continue }
                    let x = piece.x * size.width + sin(t * 2 + piece.spin) * 18
                    var pieceContext = context
                    pieceContext.translateBy(x: x, y: y)
                    pieceContext.rotate(by: .radians(t * piece.spin))
                    let rect = CGRect(x: -piece.size / 2, y: -piece.size / 4, width: piece.size, height: piece.size / 2)
                    pieceContext.fill(Path(rect), with: .color(piece.color))
                }
            }
        }
    }
}
