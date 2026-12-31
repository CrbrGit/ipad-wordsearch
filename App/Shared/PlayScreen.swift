import GameCore
import SwiftUI

/// One game on the screen. What belongs only to the look of the board is in `board`.
@Observable
final class Session: Identifiable {
    let id = UUID()
    var game: Game
    let board = BoardState()
    /// Set while the congratulations are shown.
    fileprivate(set) var ending: Ending?
    @ObservationIgnored let store: Store

    init(_ game: Game, store: Store) { (self.game, self.store) = (game, store) }

    var isOver: Bool { ending != nil }

    /// To be called after each change of the game.
    func changed() { store.save(game) }
    func undo() {
        guard !isOver, game.undo() else { return }
        changed()
        board.undone(self)
    }
    /// Congratulates. `keepsGame` leaves the game in its place, to go on with it.
    func complete(_ detail: LocalizedStringResource, figures: [(String, LocalizedStringResource)], keepsGame: Bool = false) {
        guard ending == nil else { return }
        // Kept at once: closing the app during the celebration loses nothing.
        if keepsGame { store.save(game) } else { store.finish(game) }
        ending = Ending(detail: detail, figures: figures.map { Figure(value: $0.0, label: $0.1) }, keepsGame: keepsGame)
        Sounds.play(.finish)
    }
    func goOn() { ending = nil }
}

struct Ending {
    let detail: LocalizedStringResource
    let figures: [Figure]
    let keepsGame: Bool
    let celebration = Celebration.next()
    let praise: LocalizedStringResource = ["Congratulations!", "Bravo!", "You did it!", "Brilliant!", "What a game!", "Magnificent!", "Beautifully done!"].randomElement() ?? "Bravo!"
}

struct Pill: Identifiable {
    let id: String
    let text: LocalizedStringResource
}

struct PlayScreen: View {
    let session: Session
    @Environment(Navigator.self) private var navigator
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reducesMotion
    @AppStorage("showTimer") private var showsTimer = false
    @AppStorage("table") private var table = TableStyle.felt
    @State private var showsMenu = false
    @State private var question: Question?
    @State private var showsMessage = false

    private enum Question { case again, restart }

    var body: some View {
        VStack(spacing: 6) {
            bar
            BoardView(session: session).frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(.top, 6)
        .background(table.color.ignoresSafeArea())
        .overlay {
            if let ending = session.ending, !reducesMotion { GeometryReader { CelebrationView(ending.celebration, size: $0.size) } }
        }
        .overlay(alignment: .bottom) { if let ending = session.ending, showsMessage { message(ending) } }
        .animation(.spring(duration: 0.45), value: showsMessage)
        .environment(\.colorScheme, table.isLight ? .light : .dark)
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                if phase == .active, !session.isOver, !Task.isCancelled { session.game.facts.seconds += 1 }
            }
        }
        .task(id: session.isOver) {
            showsMessage = false
            guard session.isOver else { return }
            if !reducesMotion { try? await Task.sleep(for: .seconds(1.6)) }
            showsMessage = session.isOver
        }
        .onChange(of: phase) { if phase != .active, !session.isOver { session.changed() } }
        .confirmationDialog("Give up this game?", isPresented: Binding { question != nil } set: { if !$0 { question = nil } }, titleVisibility: .visible, presenting: question) { question in
            Button(question == .again ? "New Game" : "Start This Game Over", role: .destructive) { start(question) }.accessibilityIdentifier("give-up")
        }
    }

    private func start(_ wish: Question) { navigator.begin(wish == .again ? GameOptions.again(session.game) : GameOptions.restart(session.game)) }
    private func ask(_ wish: Question) {
        showsMenu = false
        if session.game.started { question = wish } else { start(wish) }
    }

    private var bar: some View {
        HStack(spacing: 10) {
            button("Back", "chevron.left", id: "back") {
                if !session.isOver { session.changed() }
                navigator.close()
            }
            ForEach(session.status) { pill in Text(pill.text).monospacedDigit().modifier(PillStyle()).accessibilityIdentifier(pill.id) }
            if showsTimer { Text(verbatim: TimeText.clock(session.game.facts.seconds)).monospacedDigit().modifier(PillStyle()).accessibilityLabel(Text("Time spent")).accessibilityIdentifier("time") }
            Spacer(minLength: 0)
            BoardButtons(session: session)
            if GameOptions.hasUndo { button("Undo", "arrow.uturn.backward", id: "undo") { session.undo() }.disabled(!session.game.canUndo || session.isOver).keyboardShortcut("z", modifiers: .command) }
            button("Options", "slider.horizontal.3", id: "options") { showsMenu = true }
                .popover(isPresented: $showsMenu) {
                    VStack(alignment: .leading, spacing: 14) {
                        OptionToggles()
                        TableChoice()
                        if GameOptions.restart(session.game) != nil { Button("Start This Game Over") { ask(.restart) }.accessibilityIdentifier("restart") }
                        Button("New Game") { ask(.again) }.accessibilityIdentifier("new-game")
                    }
                    .lineLimit(nil).fixedSize(horizontal: false, vertical: true)
                    .padding(20).frame(width: 350)
                }
        }
        .disabled(session.isOver && !showsMessage)
        .lineLimit(1)
        .padding(.horizontal, 14)
    }

    private func button(_ title: LocalizedStringResource, _ symbol: String, id: String, action: @escaping () -> Void) -> some View {
        BarButton(title: title, symbol: symbol, id: id, action: action)
    }

    private func message(_ ending: Ending) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 26) { symbol(ending); praise(ending); figures(ending); buttons(ending) }
            VStack(spacing: 14) {
                HStack(spacing: 20) { symbol(ending); praise(ending) }
                HStack(spacing: 26) { figures(ending); buttons(ending) }
            }
        }
        .padding(.horizontal, 26).padding(.vertical, 16)
        .background(.regularMaterial, in: .rect(cornerRadius: 30))
        .shadow(radius: 20, y: 8)
        .padding(.horizontal, 14).padding(.bottom, 10)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
    private func symbol(_ ending: Ending) -> some View { Text(verbatim: ending.celebration.symbol).font(.system(size: 54)).accessibilityHidden(true) }
    private func praise(_ ending: Ending) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(ending.praise).font(.system(.title, design: .rounded, weight: .heavy)).accessibilityIdentifier("finish-message")
            Text(ending.detail)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(idealWidth: 330, maxWidth: 360, alignment: .leading)
    }
    private func figures(_ ending: Ending) -> some View {
        HStack(spacing: 20) {
            ForEach(ending.figures.indices, id: \.self) { ending.figures[$0] }
            if showsTimer { Figure(value: TimeText.clock(session.game.facts.seconds), label: "Time") }
        }
        .fixedSize()
    }
    private func buttons(_ ending: Ending) -> some View {
        HStack(spacing: 12) {
            if ending.keepsGame { Button(GameOptions.goOn) { session.goOn() }.buttonStyle(.bordered).accessibilityIdentifier("keep-going") } else if session.game.slot != "daily" {
                Button("New Game") { start(.again) }.buttonStyle(.bordered).accessibilityIdentifier("again")
            }
            Button("Done") { navigator.close() }.buttonStyle(.borderedProminent).accessibilityIdentifier("done")
        }
        .controlSize(.large).buttonBorderShape(.capsule)
        .fixedSize()
    }
}

struct PillStyle: ViewModifier {
    func body(content: Content) -> some View { content.font(.body.weight(.semibold)).padding(.horizontal, 16).frame(minHeight: 46).glassEffect(.regular, in: .capsule) }
}

struct BarButton: View {
    let title: LocalizedStringResource
    let symbol: String
    let id: String
    let action: () -> Void

    var body: some View {
        Button(action: action) { Label { Text(title) } icon: { Image(systemName: symbol) }.labelStyle(.iconOnly).font(.title3.weight(.medium)).frame(width: 46, height: 46).contentShape(.circle) }
            .buttonStyle(.plain)
            .glassEffect(.regular.interactive(), in: .circle)
            .accessibilityIdentifier(id)
    }
}

struct Figure: View {
    let value: String
    let label: LocalizedStringResource

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.title2.bold()).monospacedDigit()
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}
