import Foundation
import GameCore

/// Everything the player creates, in one small file on this iPad with the format of a backup. Written at each move.
@Observable
final class Store {
    /// Games in progress. There is one per slot.
    private(set) var games: [String: Game] = [:]
    /// Latest first.
    private(set) var results: [Outcome] = []
    var hasFailed = false
    @ObservationIgnored private var hasWarned = false
    private let file: URL

    init(file: URL) {
        self.file = file
        guard let data = try? Data(contentsOf: file) else { return }
        do { take(try Backup(file: data)) } catch {
            // Kept aside instead of overwritten.
            let aside = file.deletingPathExtension().appendingPathExtension("damaged.json")
            try? FileManager.default.removeItem(at: aside)
            try? FileManager.default.moveItem(at: file, to: aside)
        }
    }

    private func take(_ backup: Backup) {
        for game in backup.games where games[game.slot].map({ $0.facts.updatedAt < game.facts.updatedAt }) ?? true { games[game.slot] = game }
        var all = Dictionary(results.map { ($0.id, $0) }) { $1 }
        for result in backup.results { all[result.id] = result }
        results = all.values.sorted { $0.finishedAt > $1.finishedAt }
    }
    private func write() {
        do {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try backup().file().write(to: file, options: .atomic)
        } catch {
            if !hasWarned { (hasFailed, hasWarned) = (true, true) }
        }
    }

    func save(_ game: Game) {
        keep(game)
        write()
    }
    private func keep(_ game: Game) {
        games[game.slot] = game
        games[game.slot]?.facts.updatedAt = Facts.now()
    }
    /// Begins a game. An earlier one in its place counts as given up, if it was really played.
    func begin(_ game: Game) {
        if let earlier = games[game.slot], earlier.started { note(earlier) }
        save(game)
    }
    private func note(_ game: Game) {
        results.removeAll { $0.id == game.id }
        results.insert(game.outcome(), at: 0)
    }
    func record(_ game: Game) {
        note(game)
        write()
    }
    func unrecord(_ game: Game) {
        guard results.contains(where: { $0.id == game.id }) else { return }
        results.removeAll { $0.id == game.id }
        write()
    }
    /// Records the result and removes the game.
    func finish(_ game: Game) {
        games[game.slot] = nil
        record(game)
    }

    func backup() -> Backup { Backup(settings: Settings.current(), games: games.values.sorted { $0.slot < $1.slot }, results: results) }
    /// Adds a backup to what is there; of two games in the same place the later one stays.
    func merge(_ backup: Backup) {
        take(backup)
        Settings.apply(backup.settings)
        write()
    }
    func clear() {
        (games, results) = ([:], [])
        try? FileManager.default.removeItem(at: file)
    }
}
