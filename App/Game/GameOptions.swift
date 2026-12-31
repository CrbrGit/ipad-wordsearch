import GameCore
import SwiftUI

/// What the shared screens have to know about this game.
enum GameOptions {
    static let defaults: [String: Setting] = ["table": .text("linen"), "level": .text("easy")]
    static let toggles: [Option] = []
    static let hasUndo = false
    static let goOn: LocalizedStringResource = "Continue"

    /// That of the words: the language of the app.
    static var language: String { Bundle.main.preferredLocalizations.first?.hasPrefix("fr") == true ? "fr" : "en" }
    static func fresh(_ theme: String, _ level: Level) -> Game? { try? Game(language: language, theme: theme, level: level, seed: .random(in: 0...(.max))) }
    /// The next grid has another theme.
    static func again(_ game: Game) -> Game? { Lists.themes.filter { $0 != game.theme }.randomElement().flatMap { fresh($0, game.level) } }
    static func restart(_ game: Game) -> Game? { try? game.fresh() }
}

extension Session {
    var status: [Pill] { [Pill(id: "found", text: "\(game.found.count) of \(game.words.count) words")] }
}

extension Level {
    var name: LocalizedStringResource {
        switch self {
        case .easy: "Easy"
        case .medium: "Medium"
        case .hard: "Hard"
        }
    }
    var explanation: LocalizedStringResource {
        switch self {
        case .easy: "Words run right, down, and slanting down."
        case .medium: "Words run right, left, down and slanting."
        case .hard: "Words run in all directions, backwards too."
        }
    }
}

struct Theme: Identifiable {
    let id: String
    static let all = Lists.themes.map(Theme.init)

    var name: LocalizedStringResource {
        switch id {
        case "animals": "Animals"
        case "birds": "Birds"
        case "garden": "Garden"
        case "trees": "Trees"
        case "fruit": "Fruit and Vegetables"
        case "kitchen": "In the Kitchen"
        case "meals": "Food"
        case "sea": "Seaside"
        case "weather": "Weather"
        case "house": "Around the House"
        case "clothes": "Clothes"
        case "body": "Human Body"
        case "jobs": "Jobs"
        case "music": "Music"
        case "sports": "Sports"
        case "travel": "Travel"
        case "countries": "Countries"
        case "cities": "Cities"
        case "nature": "Nature"
        default: "School"
        }
    }
    var symbol: String {
        ["animals": "🐘", "birds": "🦉", "garden": "🌷", "trees": "🌳", "fruit": "🍒", "kitchen": "🍳", "meals": "🥐", "sea": "🐚", "weather": "⛅️", "house": "🏡", "clothes": "🧣", "body": "✋", "jobs": "👩‍🚒",
         "music": "🎻", "sports": "🎾", "travel": "🧳", "countries": "🌍", "cities": "🏙️", "nature": "⛰️", "school": "✏️"][id] ?? "🔤"
    }
}
