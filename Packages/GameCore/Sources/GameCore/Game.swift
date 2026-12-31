import Foundation

/// A game of word search. It is stored with its letters and words, so new lists change nothing in games already begun.
public struct Game: Sendable, Codable, Identifiable {
    public static let app = "wordsearch"

    public var facts: Facts
    /// Only for the grid of the day.
    public let day: Int?
    public let language: String, theme: String, level: Level, letters: [Character], places: [Place]
    /// The cells of each word.
    public let words: [[Int]]
    public private(set) var found: [Int]
    public var hints: Int

    public init(facts: Facts? = nil, day: Int? = nil, language: String, theme: String, level: Level, grid: String, places: [Place], found: [Int] = [], hints: Int = 0) throws {
        letters = Array(grid)
        guard Lists.all[language] != nil, Lists.themes.contains(theme), letters.count == level.size * level.size, letters.allSatisfy({ ("A"..."Z").contains($0) }), !places.isEmpty,
              Set(found).count == found.count, found.allSatisfy(places.indices.contains), hints >= 0 else { throw Failure.notAGame }
        self.facts = try facts ?? Facts()
        (self.day, self.language, self.theme, self.level, self.places, self.found, self.hints) = (day, language, theme, level, places, found, hints)
        let all = letters
        words = try places.map { place in
            let text = Grid.letters(place.text)
            guard all.indices.contains(place.start), Grid.directions.indices.contains(place.direction), text.count > 1,
                  let cells = Grid.line(level.size, from: place.start, place.direction, text.count), zip(cells, text).allSatisfy({ all[$0] == $1 }) else { throw Failure.notAGame }
            return cells
        }
    }
    public init(day: Int? = nil, language: String, theme: String, level: Level, seed: UInt32) throws {
        let made = Grid.make(language: language, theme: theme, level: level, seed: seed)
        try self.init(day: day, language: language, theme: theme, level: level, grid: made.letters, places: made.words)
    }
    /// The same grid from the beginning.
    public func fresh() throws -> Game { try Game(day: day, language: language, theme: theme, level: level, grid: String(letters), places: places) }
    /// The same grid for everybody with the same language on the same day.
    public static func daily(_ day: Int) -> (theme: String, level: Level, seed: UInt32) {
        var random = SeededRandom(seed: mixed(Day.seed, day))
        return (Lists.themes[random.below(Lists.themes.count)], .medium, random.next())
    }

    public var id: String { facts.id }
    public var size: Int { level.size }
    public var slot: String { day == nil ? level.rawValue : "daily" }
    public var isWon: Bool { found.count == words.count }
    public var started: Bool { !found.isEmpty }
    public var canUndo: Bool { false }
    @discardableResult public mutating func undo() -> Bool { false }

    /// Marks the word between these two cells, in either order. Gives its number, or nil when there is none.
    @discardableResult public mutating func mark(_ from: Int, _ to: Int) -> Int? {
        guard let index = words.indices.first(where: { i in !found.contains(i) && [[from, to], [to, from]].contains([words[i][0], words[i][words[i].count - 1]]) }) else { return nil }
        found.append(index)
        return index
    }

    public func outcome(finishedAt: Double = Facts.now()) -> Outcome {
        Outcome(id: id, slot: slot, day: day, won: isWon, theme: theme, level: level, words: found.count, hints: hints, seconds: facts.seconds, finishedAt: finishedAt)
    }

    // MARK: Storing

    private enum Key: String, CodingKey { case id, day, language, theme, level, grid, words, found, hints, seconds, updatedAt }
    public init(from decoder: any Decoder) throws {
        let r = try decoder.container(keyedBy: Key.self)
        let facts = try Facts(id: r.decode(String.self, forKey: .id), seconds: r.decode(Double.self, forKey: .seconds), updatedAt: r.decode(Double.self, forKey: .updatedAt))
        try self.init(facts: facts, day: r.decodeIfPresent(Int.self, forKey: .day), language: r.decode(String.self, forKey: .language), theme: r.decode(String.self, forKey: .theme),
                      level: r.decode(Level.self, forKey: .level), grid: r.decode(String.self, forKey: .grid), places: r.decode([Place].self, forKey: .words),
                      found: r.decode([Int].self, forKey: .found), hints: r.decode(Int.self, forKey: .hints))
    }
    public func encode(to encoder: any Encoder) throws {
        var r = encoder.container(keyedBy: Key.self)
        try r.encode(id, forKey: .id)
        try r.encode(day, forKey: .day)
        try r.encode(language, forKey: .language)
        try r.encode(theme, forKey: .theme)
        try r.encode(level, forKey: .level)
        try r.encode(String(letters), forKey: .grid)
        try r.encode(places, forKey: .words)
        try r.encode(found, forKey: .found)
        try r.encode(hints, forKey: .hints)
        try r.encode(facts.seconds, forKey: .seconds)
        try r.encode(facts.updatedAt, forKey: .updatedAt)
    }
}

/// In files a list of text, cell and direction.
extension Place: Codable {
    public init(from decoder: any Decoder) throws {
        var list = try decoder.unkeyedContainer()
        self.init(text: try list.decode(String.self), start: try list.decode(Int.self), direction: try list.decode(Int.self))
    }
    public func encode(to encoder: any Encoder) throws {
        var list = encoder.unkeyedContainer()
        try list.encode(text)
        try list.encode(start)
        try list.encode(direction)
    }
}

/// How a game ended.
public struct Outcome: Codable, Identifiable, Equatable, Sendable {
    public var id: String, slot: String, day: Int?, won: Bool, theme: String, level: Level, words: Int, hints: Int, seconds: Double, finishedAt: Double
    var isUsable: Bool { (slot == "daily" || Level(rawValue: slot) != nil) && Lists.themes.contains(theme) && words >= 0 && hints >= 0 }

    private enum Key: String, CodingKey { case id, slot, day, won, theme, level, words, hints, seconds, finishedAt }
    /// Written out because the web app wants `day` even when it is null.
    public func encode(to encoder: any Encoder) throws {
        var r = encoder.container(keyedBy: Key.self)
        try r.encode(id, forKey: .id)
        try r.encode(slot, forKey: .slot)
        try r.encode(day, forKey: .day)
        try r.encode(won, forKey: .won)
        try r.encode(theme, forKey: .theme)
        try r.encode(level, forKey: .level)
        try r.encode(words, forKey: .words)
        try r.encode(hints, forKey: .hints)
        try r.encode(seconds, forKey: .seconds)
        try r.encode(finishedAt, forKey: .finishedAt)
    }
}
