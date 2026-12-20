import SkullTallyCore
import SwiftUI

@main
struct SkullTallyApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

/// Placeholder until step 2 (players and bids): shows a sample game's standings.
struct ContentView: View {
    private let game: Game = {
        let anne = Player(name: "Anne"), bart = Player(name: "Bart")
        return Game(players: [anne, bart], rounds: [
            Round(number: 1, entries: [
                anne.id: PlayerRound(bid: 1, tricks: 1),
                bart.id: PlayerRound(bid: 0, tricks: 1),
            ]),
        ])
    }()

    var body: some View {
        NavigationStack {
            List(game.standings, id: \.player.id) { row in
                LabeledContent(row.player.name, value: "\(row.total)")
            }
            .navigationTitle("Skull Tally")
        }
    }
}
