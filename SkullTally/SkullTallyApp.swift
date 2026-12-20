import SwiftData
import SwiftUI

@main
struct SkullTallyApp: App {
    private let container: ModelContainer
    @State private var store: GameStore

    init() {
        do {
            container = try ModelContainer(for: SavedGame.self)
        } catch {
            fatalError("Can't open the saved games: \(error)")
        }
        _store = State(initialValue: GameStore(context: container.mainContext))
    }

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                if let game = store.game {
                    GameView(game: game, store: store)
                } else {
                    NewGameView(lastPlayers: store.lastPlayerNames) { store.start(names: $0) }
                }
            }
            .animation(.default, value: store.game == nil)
        }
        .modelContainer(container)
    }
}
