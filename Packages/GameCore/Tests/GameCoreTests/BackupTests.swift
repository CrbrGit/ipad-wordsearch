import Foundation
import Testing
@testable import GameCore

/// Examples made by the web app, `tests/vectors.mjs`.
nonisolated(unsafe) let vectors = try! JSONSerialization.jsonObject(with: Data(contentsOf: Bundle.module.url(forResource: "Resources/vectors", withExtension: "json")!)) as! [String: Any]
func decoded<T: Decodable>(_ key: String, as type: T.Type = T.self) throws -> T { try JSONDecoder().decode(T.self, from: JSONSerialization.data(withJSONObject: vectors[key]!)) }

@Test func backupOfTheWebAppComesBackUnchanged() throws {
    let file = try JSONSerialization.data(withJSONObject: vectors["backup"]!), backup = try Backup(file: file)
    #expect(backup.games.count == 1 && backup.results.count == 1)
    #expect(backup.settings["table"] == .text("navy") && backup.settings["sounds"] == .flag(false))
    let again = try JSONSerialization.jsonObject(with: backup.file()) as! NSDictionary
    #expect(again == vectors["backup"] as! NSDictionary)
}

@Test func damagedPartsAreLeftOut() throws {
    var content = vectors["backup"] as! [String: Any]
    let game = (content["games"] as! [[String: Any]])[0], result = (content["results"] as! [[String: Any]])[0]
    content["games"] = [game.merging(["id": "A B"]) { $1 }, game.merging(["seconds": -1]) { $1 }, 5, game.filter { $0.key != "updatedAt" }, game]
    content["results"] = [result.merging(["slot": "x"]) { $1 }, result.merging(["won": "yes"]) { $1 }, NSNull(), result]
    content["settings"] = 3
    let backup = try Backup(file: JSONSerialization.data(withJSONObject: content))
    #expect(backup.games.count == 1 && backup.results.count == 1 && backup.settings.isEmpty)
    #expect(throws: (any Error).self) { try Backup(file: Data(#"{"format":"other-backup","version":1,"games":[],"results":[]}"#.utf8)) }
    #expect(throws: (any Error).self) { try Backup(file: Data("nonsense".utf8)) }
}

@Test func daysAreCountedAsInTheWebApp() {
    var utc = Calendar(identifier: .gregorian)
    utc.timeZone = .gmt
    #expect(Day.number(Date(timeIntervalSinceReferenceDate: 0), calendar: utc) == 0)
    #expect(Day.number(Date(timeIntervalSinceReferenceDate: 86_400 * 9496 + 50_000), calendar: utc) == 9496)
}
