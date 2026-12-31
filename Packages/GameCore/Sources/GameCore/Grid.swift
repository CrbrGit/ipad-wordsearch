import Foundation

public enum Level: String, CaseIterable, Codable, Sendable {
    case easy, medium, hard
    public var size: Int { switch self { case .easy: 10; case .medium: 12; case .hard: 15 } }
    public var words: Int { switch self { case .easy: 8; case .medium: 12; case .hard: 18 } }
    /// How many of the directions are used.
    var directions: Int { switch self { case .easy: 3; case .medium: 5; case .hard: 8 } }
}

/// A word in a grid: its text, its first cell and its direction.
public struct Place: Equatable, Sendable { public var text: String, start: Int, direction: Int }

/// Makes the grids. The same seed gives the same grid as in the web app, `site/js/game.js`.
public enum Grid {
    /// Steps right and down. The first are the easiest to read.
    public static let directions = [(1, 0), (0, 1), (1, 1), (1, -1), (-1, 0), (0, -1), (-1, -1), (-1, 1)]
    /// Letters to fill the gaps, the frequent ones more often.
    private static let fill = Array("AAAAAABBCCCDDDEEEEEEEEEFFGGHHIIIIIJKLLLLMMMNNNNNOOOOOPPPQRRRRRSSSSSTTTTTUUUUVVWXYZ".utf8)

    /// A word as it stands in the grid.
    public static func letters(_ word: String) -> String {
        let plain = word.lowercased().replacingOccurrences(of: "œ", with: "oe").replacingOccurrences(of: "æ", with: "ae").decomposedStringWithCanonicalMapping
        return String(String.UnicodeScalarView(plain.unicodeScalars.filter { ("a"..."z").contains($0) })).uppercased()
    }

    /// The cells of a line, or nil when it leaves the grid.
    public static func line(_ size: Int, from start: Int, _ direction: Int, _ length: Int) -> [Int]? {
        let (dx, dy) = directions[direction], x = start % size, y = start / size, endX = x + dx * (length - 1), endY = y + dy * (length - 1)
        guard (0..<size).contains(endX), (0..<size).contains(endY) else { return nil }
        return (0..<length).map { (y + dy * $0) * size + x + dx * $0 }
    }
    /// How often these letters can be read in the grid, in any direction.
    private static func count(_ grid: [UInt8], _ size: Int, _ letters: [UInt8]) -> Int {
        var found = 0
        for start in grid.indices where grid[start] == letters[0] {
            for d in 0..<8 { if let cells = line(size, from: start, d, letters.count), zip(cells, letters).allSatisfy({ grid[$0] == $1 }) { found += 1 } }
        }
        return found
    }

    public static func make(language: String, theme: String, level: Level, seed: UInt32) -> (letters: String, words: [Place]) {
        let size = level.size, words = Lists.words(language, theme)
        var random = SeededRandom(seed: seed)
        while true {
            var chosen: [(word: String, letters: String)] = []
            for word in random.shuffled(words) {
                let letters = letters(word), back = String(letters.reversed())
                // No word may hide in another one.
                if chosen.count < level.words, letters.count >= 3, letters.count <= size,
                   !chosen.contains(where: { $0.letters.contains(letters) || letters.contains($0.letters) || $0.letters.contains(back) || back.contains($0.letters) }) { chosen.append((word, letters)) }
            }
            // The longest first, while there is room.
            var cells = [UInt8](repeating: 0, count: size * size), places: [Place] = []
            for (_, (word, text)) in chosen.enumerated().sorted(by: { ($1.element.letters.count, $0.offset) < ($0.element.letters.count, $1.offset) }) {
                let letters = Array(text.utf8)
                for _ in 0..<300 {
                    let direction = random.below(level.directions), start = random.below(size * size)
                    guard let line = line(size, from: start, direction, letters.count), zip(line, letters).allSatisfy({ cells[$0] == 0 || cells[$0] == $1 }) else { continue }
                    for (cell, letter) in zip(line, letters) { cells[cell] = letter }
                    places.append(Place(text: word, start: start, direction: direction))
                    break
                }
            }
            if places.count < chosen.count { continue }
            for _ in 0..<20 {
                let grid = cells.map { $0 == 0 ? fill[random.below(fill.count)] : $0 }
                // By chance a word might stand there twice.
                if chosen.allSatisfy({ count(grid, size, Array($0.letters.utf8)) == 1 }) {
                    return (String(decoding: grid, as: UTF8.self), places.sorted { $0.text.utf16.lexicographicallyPrecedes($1.text.utf16) })
                }
            }
        }
    }
}
