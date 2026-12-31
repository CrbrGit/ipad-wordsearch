import Foundation
import Testing
@testable import GameCore

struct Example: Decodable { let language: String, theme: String, level: Level, seed: UInt32, grid: String, words: [Place] }
struct Daily: Decodable { let theme: String, level: Level, seed: UInt32, day: Int }

@Test func sameWordsAsTheWebApp() throws {
    let lists = try decoded("lists", as: [String: [String: [String]]].self)
    for (language, themes) in lists { for theme in Lists.themes { #expect(Lists.words(language, theme) == themes[theme]) } }
    #expect(Set(lists.keys) == Set(Lists.all.keys))
    for pair in try decoded("letters", as: [[String]].self) { #expect(Grid.letters(pair[0]) == pair[1]) }
    for daily in try decoded("days", as: [Daily].self) { #expect(Game.daily(daily.day) == (daily.theme, daily.level, daily.seed)) }
}

@Test func sameGridsAsTheWebApp() throws {
    for example in try decoded("grids", as: [Example].self) {
        let made = Grid.make(language: example.language, theme: example.theme, level: example.level, seed: example.seed)
        #expect(made.letters == example.grid && made.words == example.words, "\(example.language) \(example.theme) \(example.level)")
    }
}

@Test func wordsAreMarkedFromEitherEndOnce() throws {
    var game = try Game(language: "fr", theme: "sea", level: .hard, seed: 9)
    let first = game.words[1]
    #expect(game.mark(first[0], first[1]) == nil)
    #expect(game.mark(first.last!, first[0]) == 1)
    #expect(game.mark(first[0], first.last!) == nil)
    for word in game.words { game.mark(word[0], word.last!) }
    #expect(game.isWon)
    #expect(try !game.fresh().started)
    #expect(throws: Failure.self) { try Game(language: "de", theme: "sea", level: .easy, grid: String(game.letters), places: game.places) }
}
