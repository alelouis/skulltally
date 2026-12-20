import SwiftUI

@main
struct SkullTallyApp: App {
    @State private var store = GameStore()

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                if let game = store.game {
                    GameView(game: game, store: store)
                } else {
                    NewGameView { store.start(names: $0) }
                }
            }
            .animation(.default, value: store.game == nil)
        }
    }
}
