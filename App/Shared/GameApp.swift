import GameCore
import SwiftUI

@main
struct GameApp: App {
    @State private var store: Store
    @State private var navigator: Navigator

    init() {
        Settings.register()
        let store = Store(file: LaunchOption.file)
        LaunchOption.fill(store)
        _store = State(initialValue: store)
        _navigator = State(initialValue: Navigator(store: store))
        Sounds.prepare()
    }

    var body: some Scene {
        WindowGroup { RootView().environment(store).environment(navigator) }
    }
}

/// Switches used by the automated tests only.
private enum LaunchOption {
    private static var isTesting: Bool { ProcessInfo.processInfo.arguments.contains("-ui-testing") }

    static var file: URL {
        isTesting ? URL.temporaryDirectory.appending(path: "ui-testing.json") : URL.applicationSupportDirectory.appending(path: "games.json")
    }
    /// Begins with the backup given by the test, or with nothing; `-keeps-data` goes on with what the last launch left.
    static func fill(_ store: Store) {
        guard isTesting, !ProcessInfo.processInfo.arguments.contains("-keeps-data") else { return }
        if let app = Bundle.main.bundleIdentifier { UserDefaults.standard.removePersistentDomain(forName: app) }
        store.clear()
        if let text = ProcessInfo.processInfo.environment["GAME_DATA"], let backup = try? Backup(file: Data(text.utf8)) { store.merge(backup) }
    }
}

/// Opens games from anywhere in the app.
@Observable
final class Navigator {
    private(set) var session: Session?
    private let store: Store
    init(store: Store) { self.store = store }

    func open(_ game: Game) { session = Session(game, store: store) }
    func begin(_ game: Game?) {
        guard let game else { return }
        store.begin(game)
        open(game)
    }
    func close() { session = nil }
}

struct RootView: View {
    @Environment(Navigator.self) private var navigator
    @Environment(Store.self) private var store

    var body: some View {
        @Bindable var store = store
        TabView {
            Tab("Play", systemImage: "play") { NavigationStack { PlayPage() } }
            Tab("Results", systemImage: "trophy") { NavigationStack { ResultsPage() } }
            Tab("Settings", systemImage: "gearshape") { NavigationStack { SettingsPage() } }
        }
        .fullScreenCover(isPresented: Binding { navigator.session != nil } set: { if !$0 { navigator.close() } }) {
            if let session = navigator.session { PlayScreen(session: session).id(session.id) }
        }
        .alert("Your progress could not be saved", isPresented: $store.hasFailed) {} message: { Text("Check that this iPad has free storage.") }
    }
}
