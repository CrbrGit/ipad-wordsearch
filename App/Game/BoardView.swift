import GameCore
import SwiftUI

@Observable
final class BoardState {
    /// The two ends of the mark being made. When only tapped it stays until the other end is tapped.
    fileprivate(set) var first: Int?
    fileprivate(set) var last: Int?
    fileprivate(set) var isTouching = false
    fileprivate(set) var isWaiting = false
    fileprivate(set) var hinted: Int?
    fileprivate(set) var misses = 0

    func undone(_ session: Session) {}
    fileprivate func clear() { (first, last, isWaiting, isTouching) = (nil, nil, false, false) }

    fileprivate func touch(_ point: CGPoint, side: Double, _ session: Session) {
        guard !session.isOver else { return }
        let n = session.game.size
        if !isTouching {
            let x = Int(point.x / side), y = Int(point.y / side)
            guard (0..<n).contains(x), (0..<n).contains(y) else { return }
            isTouching = true
            // The second of two taps.
            if isWaiting, first != y * n + x {} else { (first, last, isWaiting) = (y * n + x, y * n + x, false) }
        }
        if let first { last = Self.snapped(point, side, first, n) }
    }
    fileprivate func release(_ session: Session) {
        guard isTouching, let first, let last else { return }
        isTouching = false
        if first == last { isWaiting = true; return }
        clear()
        guard session.game.mark(first, last) != nil else { misses += 1; return }
        hinted = nil
        Sounds.play(.snap)
        session.changed()
        guard session.game.isWon else { return }
        Task {
            try? await Task.sleep(for: .seconds(0.5))
            session.complete("You found all \(session.game.words.count) words.", figures: [(session.game.words.count.formatted(), "Words"), (session.game.hints.formatted(), "Hints")])
        }
    }
    /// The end of the straight line that comes closest to the finger.
    private static func snapped(_ point: CGPoint, _ side: Double, _ first: Int, _ n: Int) -> Int {
        let dx = point.x / side - Double(first % n) - 0.5, dy = point.y / side - Double(first / n) - 0.5
        guard hypot(dx, dy) >= 0.5 else { return first }
        let turn = (atan2(dy, dx) / (.pi / 4)).rounded() * .pi / 4, step = (Int(cos(turn).rounded()), Int(sin(turn).rounded()))
        guard let direction = GameCore.Grid.directions.firstIndex(where: { $0 == step }) else { return first }
        for length in stride(from: Int(max(abs(dx), abs(dy)).rounded()) + 1, to: 1, by: -1) { if let cells = GameCore.Grid.line(n, from: first, direction, length) { return cells[length - 1] } }
        return first
    }
    func hint(_ session: Session) {
        guard !session.isOver, let index = session.game.words.indices.first(where: { !session.game.found.contains($0) }) else { return }
        session.game.hints += 1
        session.changed()
        hinted = index
        Task {
            try? await Task.sleep(for: .seconds(3.2))
            if hinted == index { hinted = nil }
        }
    }
}

struct BoardButtons: View {
    let session: Session
    var body: some View { BarButton(title: "Hint", symbol: "lightbulb", id: "hint") { session.board.hint(session) }.disabled(session.isOver) }
}

struct BoardView: View {
    let session: Session
    private static let colors = [0xF2A93B, 0x58B368, 0x5AA9E6, 0xE27396, 0xA98BE0, 0x4FB9AF, 0xE8825A, 0xC0B03C].map { Color(hex: $0) }
    private var game: Game { session.game }

    var body: some View {
        GeometryReader { space in
            let isBeside = space.size.width > space.size.height * 1.1
            let side = max(50, isBeside ? min(space.size.height - 18, space.size.width - 290) : min(space.size.width - 28, space.size.height * 0.74))
            let layout = isBeside ? AnyLayout(HStackLayout(alignment: .top, spacing: 18)) : AnyLayout(VStackLayout(spacing: 16))
            layout {
                grid(side)
                list(isBeside).frame(maxWidth: isBeside ? 250 : .infinity, maxHeight: isBeside ? side : .infinity, alignment: .top)
            }
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
    }

    private func grid(_ side: Double) -> some View {
        let cell = side / Double(game.size), board = session.board
        func middle(_ i: Int) -> CGPoint { CGPoint(x: (Double(i % game.size) + 0.5) * cell, y: (Double(i / game.size) + 0.5) * cell) }
        func mark(_ from: Int, _ to: Int, _ color: Color, _ opacity: Double) -> some View {
            // A point has no length, so its line would not be drawn.
            let (a, b) = (middle(from), middle(to))
            return Path { $0.move(to: a); $0.addLine(to: from == to ? CGPoint(x: b.x + 0.1, y: b.y) : b) }.stroke(color.opacity(opacity), style: StrokeStyle(lineWidth: cell * 0.78, lineCap: .round))
        }
        return ZStack {
            RoundedRectangle(cornerRadius: 20).fill(Color(hex: 0xFFFDF8)).shadow(color: .black.opacity(0.25), radius: 14, y: 8)
            ForEach(Array(game.found.enumerated()), id: \.element) { n, word in mark(game.words[word][0], game.words[word][game.words[word].count - 1], Self.colors[n % Self.colors.count], 0.5) }
            if let first = board.first { mark(first, board.last ?? first, .blue, 0.38) }
            if let hinted = board.hinted {
                Circle().fill(Color(hex: 0xFFD23F)).strokeBorder(.orange, lineWidth: 3).frame(width: cell, height: cell).position(middle(game.words[hinted][0]))
            }
            Canvas { context, _ in
                for (i, letter) in game.letters.enumerated() {
                    context.draw(Text(verbatim: String(letter)).font(.system(size: cell * 0.56, weight: .semibold, design: .rounded)).foregroundStyle(Color(hex: 0x1F232B)), at: middle(i))
                }
            }
        }
        .frame(width: side, height: side)
        .contentShape(.rect)
        .gesture(DragGesture(minimumDistance: 0).onChanged { board.touch($0.location, side: cell, session) }.onEnded { _ in board.release(session) })
        .phaseAnimator([0, -5, 5, 0], trigger: board.misses) { $0.offset(x: $1) } animation: { _ in .linear(duration: 0.07) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Letters"))
        .accessibilityValue(Text(verbatim: stride(from: 0, to: game.letters.count, by: game.size).map { String(game.letters[$0..<$0 + game.size]) }.joined(separator: ", ")))
        .accessibilityIdentifier("letters")
    }

    private func list(_ isBeside: Bool) -> some View {
        let columns = isBeside ? [GridItem(.flexible())] : [GridItem(.adaptive(minimum: 150), spacing: 10)], spacing = isBeside ? 6.0 : 9
        return ScrollView {
            LazyVGrid(columns: columns, spacing: spacing) {
                ForEach(game.places.indices, id: \.self) { i in
                    let place = game.found.firstIndex(of: i), isHinted = session.board.hinted == i
                    Text(verbatim: game.places[i].text.uppercased(with: Locale(identifier: game.language)))
                        .font(.body.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.6)
                        .strikethrough(place != nil)
                        .foregroundStyle(Color(hex: 0x1F232B).opacity(place == nil ? 1 : 0.6))
                        .padding(.horizontal, 14).padding(.vertical, 6)
                        .frame(maxWidth: .infinity, alignment: isBeside ? .leading : .center)
                        .background(isHinted ? Color(hex: 0xFFD23F) : place.map { Self.colors[$0 % Self.colors.count].mix(with: .white, by: 0.5) } ?? .white.opacity(0.92), in: .capsule)
                        .accessibilityValue(place == nil ? Text(verbatim: "") : Text("Found"))
                        .accessibilityIdentifier("word-\(i)")
                }
            }
        }
        .scrollBounceBehavior(.basedOnSize)
    }
}
