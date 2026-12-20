import Foundation
import Observation
import SkullTallyCore
import SwiftData
import WidgetKit

/// The game being played, saved after every change so a closed app picks up where it was.
@MainActor
@Observable
final class GameStore {
    static let playerRange = 2...8

    private(set) var game: Game?
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
        #if DEBUG
        // xcrun simctl launch booted com.alelouis.skulltally -demo
        if ProcessInfo.processInfo.arguments.contains("-demo") {
            // one demo at a time: earlier unfinished games would otherwise pile up
            try? context.delete(model: SavedGame.self, where: #Predicate { !$0.isFinished })
            game = .demo
            save()
            return
        }
        #endif
        game = Self.unfinishedGame(in: context)
        if game != nil { publishToWidget() }
    }

    func start(names: [String]) {
        game = Game(players: names.map { Player(name: $0) })
        save()
    }

    func setBids(_ bids: [Player.ID: Int]) {
        game?.setBids(bids)
        save()
    }

    func saveResults(_ round: Round) {
        game?.updateCurrentRound(round)
        save()
    }

    func replaceRound(_ round: Round) {
        game?.replaceRound(round)
        save()
    }

    /// A new game with the same players in the same seats; the finished one stays saved.
    func rematch() {
        game = game?.rematch()
        save()
    }

    /// Leaves a finished game: it stays saved.
    func close() {
        game = nil
    }

    /// The players of the most recently played game, in their seats, to start the next one.
    var lastPlayerNames: [String] {
        var descriptor = FetchDescriptor<SavedGame>(sortBy: [SortDescriptor(\.updatedAt, order: .reverse)])
        descriptor.fetchLimit = 1
        return (try? context.fetch(descriptor))?.first?.playerNames ?? []
    }

    /// Abandons the game being played: it's deleted.
    func abandon() {
        if let id = game?.id, let record = record(id: id) {
            context.delete(record)
            try? context.save()
        }
        game = nil
        LeaderboardSnapshot.clear()
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func save() {
        guard let game else { return }
        do {
            if let record = record(id: game.id) {
                try record.update(from: game)
            } else {
                context.insert(try SavedGame(game: game))
            }
            try context.save()
        } catch {
            assertionFailure("Saving the game failed: \(error)")
        }
        publishToWidget()
    }

    /// The home-screen widget shows the latest game's standings, finished or not.
    private func publishToWidget() {
        guard let game else { return }
        LeaderboardSnapshot(game: game).save()
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func record(id: UUID) -> SavedGame? {
        var descriptor = FetchDescriptor<SavedGame>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    private static func unfinishedGame(in context: ModelContext) -> Game? {
        var descriptor = FetchDescriptor<SavedGame>(
            predicate: #Predicate { !$0.isFinished },
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)])
        descriptor.fetchLimit = 1
        return (try? context.fetch(descriptor))?.first?.game
    }
}
