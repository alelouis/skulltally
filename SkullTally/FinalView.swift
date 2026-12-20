import SkullTallyCore
import SwiftUI

/// After round 10: podium for the top three, confetti, then everyone's total.
/// With Reduce Motion on, the podium is shown already risen and there's no confetti.
struct FinalView: View {
    let game: Game
    let onShowTable: () -> Void
    let onNewGame: () -> Void

    @State private var risen = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        List {
            Section {
                Podium(standings: Array(game.standings.prefix(3)), risen: risen)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
            }

            if game.players.count > 3 {
                Section("Les autres") {
                    ForEach(Array(game.standings.enumerated().dropFirst(3)), id: \.element.player.id) { index, row in
                        HStack {
                            Text("\(index + 1)")
                                .font(.headline.monospacedDigit())
                                .foregroundStyle(.secondary)
                                .frame(width: 24)
                            Text(row.player.name)
                            Spacer()
                            Text("\(row.total)").font(.headline.monospacedDigit())
                        }
                    }
                }
            }

            Section {
                Button("Voir le tableau des scores", systemImage: "tablecells", action: onShowTable)
                Button("Nouvelle partie", systemImage: "arrow.counterclockwise", action: onNewGame)
            }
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

/// 2nd, 1st, 3rd side by side, steps rising from the floor.
private struct Podium: View {
    let standings: [(player: Player, total: Int)]
    let risen: Bool

    private static let heights: [CGFloat] = [150, 110, 80]
    private static let colors: [Color] = [.yellow, Color(white: 0.75), .orange]

    var body: some View {
        HStack(alignment: .bottom, spacing: 10) {
            ForEach([1, 0, 2].filter { $0 < standings.count }, id: \.self) { place in
                step(place: place)
            }
        }
        .padding(.horizontal)
    }

    private func step(place: Int) -> some View {
        let row = standings[place]
        return VStack(spacing: 6) {
            if place == 0 {
                Image(systemName: "crown.fill")
                    .font(.system(size: 34))
                    .foregroundStyle(.yellow)
                    .scaleEffect(risen ? 1 : 0.2)
                    .opacity(risen ? 1 : 0)
            }
            Text(row.player.name)
                .font(place == 0 ? .title2.bold() : .headline)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text("\(row.total)")
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(.secondary)
            RoundedRectangle(cornerRadius: 12)
                .fill(Self.colors[place].gradient)
                .frame(height: risen ? Self.heights[place] : 8)
                .overlay(alignment: .top) {
                    Text("\(place + 1)")
                        .font(.largeTitle.bold())
                        .foregroundStyle(.white)
                        .shadow(radius: 2)
                        .padding(.top, 8)
                        .opacity(risen ? 1 : 0)
                }
        }
        .frame(maxWidth: 110)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(place + 1)ᵉ : \(row.player.name), \(row.total) points")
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
