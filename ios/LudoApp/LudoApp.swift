import AVFoundation
import LudoCore
import Observation
import SwiftUI
import UIKit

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
    struct MovingToken: Equatable {
        let id: Token.ID
        let point: BoardPoint
    }

    private(set) var game: Game?
    private(set) var inMatch = false
    private(set) var preferences: BoardPreferences
    private(set) var notice: String?
    private(set) var animating = false
    private(set) var rollFrame: Int?
    private(set) var visibleRoll: Int?
    private(set) var movingToken: MovingToken?
    private(set) var soundEnabled = true
    var error: String?

    private let store: MatchStore
    private let defaults: UserDefaults
    @ObservationIgnored private var pending: (Game, GameEvent)?
    @ObservationIgnored private var animationTask: Task<Void, Never>?
    @ObservationIgnored private lazy var audio = MatchAudio()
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
        soundEnabled = directory == support && (defaults.object(forKey: "match.sound") as? Bool ?? true)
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
        suspend()
        if persist(newGame) {
            game = newGame
            notice = nil
            inMatch = true
            playSound(.start)
        }
    }

    func resume() {
        inMatch = game != nil
    }

    func home() {
        suspend()
        inMatch = false
    }

    func suspend() {
        settleAnimation()
        if soundEnabled && inMatch { audio.stop() }
    }

    func toggleSound() {
        soundEnabled.toggle()
        defaults.set(soundEnabled, forKey: "match.sound")
        if !soundEnabled { audio.stop() }
    }

    func roll(reduceMotion: Bool) {
        guard !animating, var next = game, next.phase == .roll else { return }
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
            commit(next, event, roll: roll, reduceMotion: reduceMotion)
        }
    }

    func move(_ tokenID: Token.ID, reduceMotion: Bool) {
        guard !animating, var next = game, let event = next.move(tokenID) else { return }
        commit(next, event, reduceMotion: reduceMotion)
    }

    func updateLayout(vertical: Double? = nil, padding: Double? = nil) {
        preferences = BoardPreferences(vertical: vertical ?? preferences.vertical,
                                       padding: padding ?? preferences.padding)
        defaults.set(preferences.vertical, forKey: "board.vertical")
        defaults.set(preferences.padding, forKey: "board.padding")
    }

    private func persist(_ next: Game) -> Bool {
        do {
            try store.save(next)
            return true
        } catch {
            self.error = "The match couldn’t be saved. Try again."
            return false
        }
    }

    private func commit(_ next: Game, _ event: GameEvent, roll: Int? = nil, reduceMotion: Bool) {
        guard let previous = game, persist(next) else { return }
        if reduceMotion {
            if roll != nil { playSound(.dice) }
            present(next, event)
            return
        }
        let moved = zip(previous.tokens, next.tokens).first {
            $0.0.seat == previous.turn && $0.0.position != $0.1.position
        }
        let path = moved.map { Board.movementPath(from: $0.0, to: $0.1) } ?? []
        pending = (next, event)
        animating = true
        animationTask = Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                if let roll {
                    playSound(.dice)
                    for frame in 1...8 {
                        rollFrame = frame
                        try await Task.sleep(for: .milliseconds(40))
                    }
                    visibleRoll = roll
                    rollFrame = nil
                }
                if let moved {
                    movingToken = MovingToken(id: moved.0.id, point: Board.point(for: moved.0))
                    for point in path {
                        try await Task.sleep(for: .milliseconds(90))
                        withAnimation(.easeInOut(duration: 0.09)) {
                            movingToken = MovingToken(id: moved.0.id, point: point)
                        }
                        playSound(.step)
                    }
                    try await Task.sleep(for: .milliseconds(90))
                }
                settleAnimation()
            } catch {
                // The action is already saved. The caller that canceled has presented the result.
            }
        }
    }

    private func settleAnimation() {
        animationTask?.cancel()
        animationTask = nil
        guard let (next, event) = pending else { return }
        pending = nil
        movingToken = nil
        rollFrame = nil
        visibleRoll = nil
        animating = false
        present(next, event)
    }

    private func present(_ next: Game, _ event: GameEvent) {
        game = next
        switch event {
        case .moved(captured: true, reachedHome: _): playSound(.capture)
        case .moved(captured: false, reachedHome: true), .placed: playSound(.home)
        case .finished: playSound(.victory)
        default: break
        }
        notice = switch event {
        case .passed: "No legal move. Turn passed."
        case .moved(captured: true, reachedHome: _): "Capture. Roll again."
        case .moved(captured: false, reachedHome: true): "Token home. Roll again."
        case let .placed(seat): "\(next.setup.name(for: seat)) finished."
        default: nil
        }
    }

    private func playSound(_ effect: MatchAudio.Effect) {
        if soundEnabled { audio.play(effect) }
    }
}

@MainActor
private final class MatchAudio {
    enum Effect: String, CaseIterable {
        case start, dice, step, capture, home, victory
    }

    private var players: [Effect: AVAudioPlayer] = [:]

    init() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
        for effect in Effect.allCases {
            guard let data = NSDataAsset(name: "match-sound-\(effect.rawValue)")?.data,
                  let player = try? AVAudioPlayer(data: data) else { continue }
            player.volume = effect == .step ? 0.32 : 0.75
            player.prepareToPlay()
            players[effect] = player
        }
    }

    func play(_ effect: Effect) {
        guard let player = players[effect] else { return }
        if effect == .capture || effect == .home || effect == .victory {
            players[.step]?.stop()
        }
        player.currentTime = 0
        player.play()
    }

    func stop() {
        for player in players.values { player.stop() }
    }
}

struct LudoScreen: View {
    @Bindable var session: GameSession
    @Environment(\.scenePhase) private var phase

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
        .onChange(of: phase) { _, newPhase in
            if newPhase != .active { session.suspend() }
        }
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
