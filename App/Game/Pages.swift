import GameCore
import SwiftUI

struct PlayPage: View {
    @Environment(Store.self) private var store
    @Environment(Navigator.self) private var navigator
    @AppStorage("level") private var level = Level.easy

    private func state(_ game: Game) -> Text { Text("\(game.found.count) of \(game.words.count) words") }

    var body: some View {
        let day = Day.number(), grid = Game.daily(day), saved = store.games["daily"], daily = saved?.day == day ? saved : nil, won = store.results.filter(\.won), isDone = won.contains { $0.day == day }
        let theme = Theme(id: grid.theme), games = Level.allCases.compactMap { store.games[$0.rawValue] }, done = Set(won.map(\.theme))
        return ScrollView {
            VStack(spacing: 20) {
                DailyCard(title: "Grid of the Day", subtitle: theme.name, state: isDone ? Text("Finished") : daily.map(state) ?? Text("Play"), isDone: isDone) {
                    if let daily { navigator.open(daily) } else { navigator.begin(try? Game(day: day, language: GameOptions.language, theme: grid.theme, level: grid.level, seed: grid.seed)) }
                } picture: { Text(verbatim: theme.symbol).font(.system(size: 84)) }
                if !games.isEmpty {
                    VStack(spacing: 16) {
                        ForEach(games) { game in
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(Theme(id: game.theme).name).font(.title2.bold())
                                    HStack(spacing: 10) { Text(game.level.name); state(game) }.foregroundStyle(.secondary)
                                }
                                Spacer()
                                Button("Continue") { navigator.open(game) }.buttonStyle(.borderedProminent).controlSize(.large).buttonBorderShape(.capsule).accessibilityIdentifier("continue-\(game.slot)")
                            }
                        }
                    }
                    .panel()
                }
                VStack(alignment: .leading, spacing: 16) {
                    Text("New Game").font(.title2.bold())
                    Picker("Difficulty", selection: $level) { ForEach(Level.allCases, id: \.self) { Text($0.name).tag($0) } }.pickerStyle(.segmented)
                    Text(level.explanation).font(.subheadline).foregroundStyle(.secondary)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 200), spacing: 12)], spacing: 12) {
                        ForEach(Theme.all) { theme in
                            Button { navigator.begin(GameOptions.fresh(theme.id, level)) } label: {
                                HStack(spacing: 12) {
                                    Text(verbatim: theme.symbol).font(.largeTitle).accessibilityHidden(true)
                                    Text(theme.name).fontWeight(.semibold).multilineTextAlignment(.leading)
                                    Spacer(minLength: 0)
                                    if done.contains(theme.id) { Image(systemName: "checkmark").foregroundStyle(.green).accessibilityLabel(Text("Finished")) }
                                }
                                .padding(.horizontal, 14).frame(minHeight: 66)
                                .background(Color(uiColor: .tertiarySystemGroupedBackground), in: .rect(cornerRadius: 18))
                                .contentShape(.rect)
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("theme-\(theme.id)")
                        }
                    }
                    Text("Drag from the first to the last letter of a word, or tap both.").font(.subheadline).foregroundStyle(.secondary)
                }
                .panel()
            }
            .padding(20)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("Word Search")
    }
}

struct ResultsPage: View {
    @Environment(Store.self) private var store

    var body: some View {
        let won = store.results.filter(\.won), hard = won.filter { $0.level == .hard }
        return ResultsLayout(
            figures: [Figure(value: won.count.formatted(), label: "Grids finished"), Figure(value: store.results.reduce(0) { $0 + $1.words }.formatted(), label: "Words found"),
                      Figure(value: TimeText.clock(won.map(\.seconds).min() ?? 0), label: "Best time"), Figure(value: TimeText.spent(store.results.reduce(0) { $0 + $1.seconds }), label: "Time spent")],
            milestones: [Milestone(title: "First grid finished", isReached: !won.isEmpty), Milestone(title: "10 grids finished", isReached: won.count >= 10), Milestone(title: "100 grids finished", isReached: won.count >= 100),
                         Milestone(title: "A hard grid", isReached: !hard.isEmpty), Milestone(title: "A hard grid without a hint", isReached: hard.contains { $0.hints == 0 }),
                         Milestone(title: "Every theme finished", isReached: Set(won.map(\.theme)).isSuperset(of: Lists.themes)), Milestone(title: "Grid of the day finished", isReached: won.contains { $0.day != nil })],
            head: ["Theme", "Difficulty", "Hints", "Time"],
            rows: won.map { .init(id: $0.id, date: $0.finishedAt, cells: [Text(Theme(id: $0.theme).name), Text($0.level.name), Text($0.hints, format: .number), Text(verbatim: TimeText.clock($0.seconds))]) })
    }
}
