import Foundation

/// sfc32: small, fast, and gives the same numbers as the web app, `site/js/random.js`.
public struct SeededRandom: Sendable {
    private var a: UInt32
    private var b: UInt32 = 0x9E37_79B9
    private var c: UInt32 = 0x243F_6A88
    private var counter: UInt32 = 1

    public init(seed: UInt32) {
        a = seed
        for _ in 0..<12 { _ = next() }
    }

    public mutating func next() -> UInt32 {
        let t = a &+ b &+ counter
        counter = counter &+ 1
        a = b ^ (b >> 9)
        b = c &+ (c << 3)
        c = ((c << 21) | (c >> 11)) &+ t
        return t
    }

    public mutating func below(_ bound: Int) -> Int { Int(next() % UInt32(bound)) }

    /// Fisher-Yates from the end, spelled out because the standard library's algorithm may change.
    public mutating func shuffled<T>(_ items: [T]) -> [T] {
        var result = items, i = result.count - 1
        while i > 0 {
            result.swapAt(i, below(i + 1))
            i -= 1
        }
        return result
    }
}

/// Another seed for each number, from one seed.
public func mixed(_ seed: UInt32, _ number: Int) -> UInt32 { seed ^ (UInt32(truncatingIfNeeded: number) &* 0x9E37_79B9) }

public enum Day {
    /// Days since 1 January 2001 in the player's own calendar day.
    public static func number(_ date: Date = .now, calendar: Calendar = .current) -> Int {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        let day = gregorian.startOfDay(for: date)
        guard let start = gregorian.date(from: DateComponents(year: 2001, month: 1, day: 1)) else { return 0 }
        return gregorian.dateComponents([.day], from: start, to: day).day ?? 0
    }
    static let seed: UInt32 = 0xDA11_0000
}
