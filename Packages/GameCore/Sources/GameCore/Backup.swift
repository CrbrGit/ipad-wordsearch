import Foundation

public enum Failure: Error { case notAGame, notABackup }

/// A setting as it stands in a backup.
public enum Setting: Codable, Equatable, Sendable {
    case flag(Bool), text(String), other

    public init(from decoder: any Decoder) throws {
        let value = try decoder.singleValueContainer()
        if let flag = try? value.decode(Bool.self) { self = .flag(flag) } else if let text = try? value.decode(String.self) { self = .text(text) } else { self = .other }
    }
    public func encode(to encoder: any Encoder) throws {
        var value = encoder.singleValueContainer()
        switch self {
        case .flag(let flag): try value.encode(flag)
        case .text(let text): try value.encode(text)
        case .other: try value.encodeNil()
        }
    }
}

/// Everything the player created, as one file. The format of the web app, so that a player can move from one to the other.
public struct Backup: Codable, Sendable {
    public var settings: [String: Setting]
    public var games: [Game]
    public var results: [Outcome]

    public init(settings: [String: Setting] = [:], games: [Game] = [], results: [Outcome] = []) { (self.settings, self.games, self.results) = (settings, games, results) }
    public init(file: Data) throws { self = try JSONDecoder().decode(Self.self, from: file) }
    public func file() throws -> Data { try JSONEncoder().encode(self) }

    private enum Key: String, CodingKey { case format, version, settings, games, results }
    /// Something that may be damaged.
    private struct Perhaps<Value: Decodable>: Decodable {
        let value: Value?
        init(from decoder: any Decoder) throws { value = try? Value(from: decoder) }
    }

    /// Keeps only what is usable: all moves are played again. Throws when it is no backup at all.
    public init(from decoder: any Decoder) throws {
        let file = try decoder.container(keyedBy: Key.self)
        guard try file.decode(String.self, forKey: .format) == "\(Game.app)-backup", try file.decode(Int.self, forKey: .version) == 1 else { throw Failure.notABackup }
        games = try file.decode([Perhaps<Game>].self, forKey: .games).compactMap(\.value)
        results = try file.decode([Perhaps<Outcome>].self, forKey: .results).compactMap(\.value).filter { $0.isUsable && Self.isName($0.id) && $0.finishedAt >= 0 && $0.seconds >= 0 }
        settings = (try? file.decode([String: Setting].self, forKey: .settings)) ?? [:]
    }

    public func encode(to encoder: any Encoder) throws {
        var file = encoder.container(keyedBy: Key.self)
        try file.encode("\(Game.app)-backup", forKey: .format)
        try file.encode(1, forKey: .version)
        try file.encode(settings, forKey: .settings)
        try file.encode(games, forKey: .games)
        try file.encode(results, forKey: .results)
    }

    static func isName(_ id: String) -> Bool { (1...80).contains(id.utf8.count) && id.utf8.allSatisfy { (97...122).contains($0) || (48...57).contains($0) || $0 == 45 } }
}

/// What every game has besides its own rules.
public struct Facts: Sendable, Equatable {
    public var id: String, seconds: Double, updatedAt: Double
    public init(id: String = UUID().uuidString.lowercased(), seconds: Double = 0, updatedAt: Double = 0) throws {
        guard Backup.isName(id), seconds.isFinite, seconds >= 0, updatedAt.isFinite, updatedAt >= 0 else { throw Failure.notAGame }
        (self.id, self.seconds, self.updatedAt) = (id, seconds, updatedAt)
    }
    /// Milliseconds since 1970, as in the web app.
    public static func now() -> Double { (Date.now.timeIntervalSince1970 * 1000).rounded() }
}
