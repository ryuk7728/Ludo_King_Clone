import LudoCore
import Observation
import SwiftUI

@main
struct LudoApp: App {
    @State private var session = GameSession()

    var body: some Scene {
        WindowGroup {
            LudoScreen(session: session)
                .preferredColorScheme(.dark)
        }
    }
}

@MainActor @Observable
final class GameSession {
    private(set) var game: Game?
    private(set) var inMatch = false
    private(set) var preferences: BoardPreferences
    private(set) var notice: String?
    var error: String?

    private let store: MatchStore
    private let defaults: UserDefaults
    #if DEBUG
    private var testRolls: [Int] = []
    #endif

    init() {
        let support = URL.applicationSupportDirectory.appending(path: "TableLudo", directoryHint: .isDirectory)
        var directory = support
        var preferencesStore = UserDefaults.standard
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if let option = args.first(where: { $0.hasPrefix("--test-session=") }),
           let uuid = UUID(uuidString: String(option.dropFirst("--test-session=".count))) {
            directory = support.appending(path: uuid.uuidString, directoryHint: .isDirectory)
            preferencesStore = UserDefaults(suiteName: "TableLudo.UI.\(uuid.uuidString)") ?? .standard
            testRolls = args.first(where: { $0.hasPrefix("--rolls=") })?
                .dropFirst("--rolls=".count).split(separator: ",").compactMap { Int($0) } ?? []
        }
        #endif
        defaults = preferencesStore
        store = MatchStore(file: directory.appending(path: "match.json"))
        preferences = BoardPreferences(
            vertical: defaults.object(forKey: "board.vertical") as? Double ?? BoardPreferences.defaults.vertical,
            padding: defaults.object(forKey: "board.padding") as? Double ?? BoardPreferences.defaults.padding
        )
        do {
            game = try store.load()
        } catch {
            self.error = "The saved match couldn’t be opened. You can start a new game."
        }
        #if DEBUG
        if directory != support, args.contains("--near-finish"), game == nil {
            start(Game.finishingTestMatch())
        }
        #endif
    }

    func start(_ setup: MatchSetup) {
        start(Game(setup: setup))
    }

    private func start(_ newGame: Game) {
        if save(newGame) {
            notice = nil
            inMatch = true
        }
    }

    func resume() {
        inMatch = game != nil
    }

    func home() {
        inMatch = false
    }

    func roll() {
        guard var next = game, next.phase == .roll else { return }
        let roll: Int
        #if DEBUG
        if !testRolls.isEmpty {
            roll = testRolls.removeFirst()
        } else {
            roll = Int.random(in: 1...6)
        }
        #else
        roll = Int.random(in: 1...6)
        #endif
        if let event = next.roll(roll) {
            commit(next, event)
        }
    }

    func move(_ tokenID: Token.ID) {
        guard var next = game, let event = next.move(tokenID) else { return }
        commit(next, event)
    }

    func updateLayout(vertical: Double? = nil, padding: Double? = nil) {
        preferences = BoardPreferences(vertical: vertical ?? preferences.vertical,
                                       padding: padding ?? preferences.padding)
        defaults.set(preferences.vertical, forKey: "board.vertical")
        defaults.set(preferences.padding, forKey: "board.padding")
    }

    private func save(_ next: Game) -> Bool {
        do {
            try store.save(next)
            game = next
            return true
        } catch {
            self.error = "The match couldn’t be saved. Try again."
            return false
        }
    }

    private func commit(_ next: Game, _ event: GameEvent) {
        guard save(next) else { return }
        notice = switch event {
        case .passed: "No legal move. Turn passed."
        case .moved(captured: true, reachedHome: _): "Capture. Roll again."
        case .moved(captured: false, reachedHome: true): "Token home. Roll again."
        case let .placed(seat): "\(next.setup.name(for: seat)) finished."
        default: nil
        }
    }
}

struct LudoScreen: View {
    @Bindable var session: GameSession

    var body: some View {
        NavigationStack {
            ZStack {
                LudoTheme.background.ignoresSafeArea()
                if session.inMatch, let game = session.game {
                    if game.phase == .finished {
                        ResultsScreen(game: game, session: session)
                    } else {
                        MatchScreen(game: game, session: session)
                    }
                } else {
                    HomeScreen(session: session)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .tint(LudoTheme.accent)
        .alert("Table Ludo", isPresented: Binding(
            get: { session.error != nil },
            set: { if !$0 { session.error = nil } }
        )) {
            Button("OK", role: .cancel) { session.error = nil }
        } message: {
            Text(session.error ?? "")
        }
    }
}
