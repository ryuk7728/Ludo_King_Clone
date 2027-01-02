import AVFoundation
import LudoCore
import Observation
import SwiftUI
import UIKit

@main
struct LudoApp: App {
    @State private var session = GameSession()

    init() { LudoTheme.loadFont() }

    var body: some Scene {
        WindowGroup {
            LudoScreen(session: session)
                .environment(session)
                .preferredColorScheme(.dark)
        }
    }
}

@MainActor @Observable
final class GameSession {
    struct MovingToken: Equatable {
        let id: Token.ID
        let step: TokenStep
        let started: ContinuousClock.Instant

        var pose: PinPose {
            let elapsed = started.duration(to: .now).components
            return step.pose(elapsed: Double(elapsed.seconds) + Double(elapsed.attoseconds) / 1e18)
        }
    }

    private(set) var game: Game?
    private(set) var inMatch = false
    private(set) var preferences: BoardPreferences
    private(set) var diceReach: Double = MatchStage.defaultReach

    func setDiceReach(_ value: Double) {
        diceReach = min(48, max(0, value.rounded()))
        defaults.set(diceReach, forKey: "board.diceReach")
    }
    private(set) var motionPreferences: MotionPreferences
    private(set) var animating = false
    private(set) var showingRank = false
    private(set) var rollFrame: Int?
    private(set) var visibleRoll: Int?
    private(set) var movingToken: MovingToken?
    private(set) var soundEnabled = true
    var error: String?
    private(set) var profileName = ""
    private(set) var avatar = "dpdefault"
    private(set) var wins = 0
    private(set) var losses = 0

    func saveProfile(name: String, avatar: String) {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        profileName = clean.isEmpty ? "Guest" : String(clean.prefix(24))
        self.avatar = avatar
        defaults.set(profileName, forKey: "guest.name")
        defaults.set(avatar, forKey: "guest.avatar")
    }

    private(set) var musicEnabled = true
    private var foreground = false

    func setForeground(_ active: Bool) {
        foreground = active
        if !active { suspend() }
        updateMusic()
        if active && inMatch && !showingRank && game?.phase == .finished { playSound(.victory) }
    }

    func toggleMusic() {
        musicEnabled.toggle()
        defaults.set(musicEnabled, forKey: "menu.music")
        updateMusic()
    }

    func click() { playSound(.click) }

    private func updateMusic() {
        if foreground && !inMatch && musicEnabled { audio.startMusic() }
        else { audio.stopMusic() }
    }

    private let store: MatchStore
    private let defaults: UserDefaults
    @ObservationIgnored private var pending: (Game, GameEvent)?
    @ObservationIgnored private var animationTask: Task<Void, Never>?
    @ObservationIgnored private lazy var audio = MatchAudio()
    #if DEBUG
    private var testRolls: [Int] = []
    private var recordDemoAudio = false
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
            recordDemoAudio = args.contains("--record-demo-audio")
            testRolls = args.first(where: { $0.hasPrefix("--rolls=") })?
                .dropFirst("--rolls=".count).split(separator: ",").compactMap { Int($0) } ?? []
        }
        #endif
        defaults = preferencesStore
        diceReach = min(48, max(0, preferencesStore.object(forKey: "board.diceReach") as? Double
            ?? MatchStage.defaultReach))
        profileName = preferencesStore.string(forKey: "guest.name") ?? ""
        avatar = preferencesStore.string(forKey: "guest.avatar") ?? "dpdefault"
        wins = preferencesStore.integer(forKey: "stats.wins")
        losses = preferencesStore.integer(forKey: "stats.losses")
        soundEnabled = directory == support && (defaults.object(forKey: "match.sound") as? Bool ?? true)
        musicEnabled = directory == support && (defaults.object(forKey: "menu.music") as? Bool ?? true)
        store = MatchStore(file: directory.appending(path: "match.json"))
        motionPreferences = MotionPreferences(
            tokenSpeed: defaults.object(forKey: "motion.token") as? Double ?? 1,
            ringSpeed: defaults.object(forKey: "motion.ring") as? Double ?? 1,
            slide: defaults.bool(forKey: "motion.slide")
        )
        preferences = BoardPreferences(
            vertical: defaults.object(forKey: "board.vertical") as? Double ?? BoardPreferences.defaults.vertical,
            padding: defaults.object(forKey: "board.padding") as? Double ?? BoardPreferences.defaults.padding
        )
        #if DEBUG
        if recordDemoAudio { soundEnabled = true }
        if directory != support && !args.contains("--guest-setup") && profileName.isEmpty {
            profileName = "Test Guest"
        }
        #endif
        do {
            game = try store.load()
        } catch {
            self.error = "The saved match couldn’t be opened. You can start a new game."
        }
        #if DEBUG
        if directory != support, game == nil {
            if args.contains("--crowd") { start(Game.crowdedChoiceTest()) }
            else if args.contains("--near-finish") { start(Game.finishingTestMatch()) }
            else if args.contains("--neighbors") { start(Game.neighborTestMatch(stacked: args.contains("--pair"))) }
            else if args.contains("--shared-test") { start(Game.captureTestMatch()) }
            else if recordDemoAudio {
                try? FileManager.default.removeItem(at: FileManager.default.temporaryDirectory
                    .appendingPathComponent("gameplay-cues.txt"))
                start(MatchSetup(playerCount: 4, mode: .classic, firstSeat: .indigo))
                Task { @MainActor in try await self.recordMatch() }
            }
        }
        #endif
    }

    #if DEBUG
    // The simulator can spend tens of seconds resolving each accessibility query
    // when recording. Exercise the same session actions on one persistent board.
    private func recordMatch() async throws {
        func waitForMove() async throws {
            while animating { try await Task.sleep(for: .milliseconds(25)) }
        }
        func playTurn() async throws {
            roll(reduceMotion: false)
            try await waitForMove()
            if let token = game?.legalMoves.first {
                try await Task.sleep(for: .milliseconds(1500))
                move(token.id, reduceMotion: false)
                try await waitForMove()
            }
            try await Task.sleep(for: .milliseconds(950))
        }
        while !foreground { try await Task.sleep(for: .milliseconds(50)) }
        try await Task.sleep(for: .seconds(3))
        try await playTurn()
        try await playTurn()
        guard game?.turn == .coral, game?.tokens[0].position == .moving(4) else { return }
        start(Game.captureTestMatch())
        try await Task.sleep(for: .seconds(2))
        try await playTurn()
        guard game?.tokens[4].position == .yard else { return }
        try await playTurn()
        guard game?.turn == .coral, game?.tokens[0].position == .moving(8) else { return }
        for distance in [6, 17, 19, 33, 35] {
            start(Game.returnTestMatch(distance: distance))
            try await Task.sleep(for: .milliseconds(650))
            try await playTurn()
            guard game?.tokens[4].position == .yard, game?.turn == .indigo,
                  game?.phase == .roll, !animating else { return }
        }
        start(Game.rankedTestMatch())
        try await Task.sleep(for: .seconds(2))
        try await playTurn()
    }
    #endif

    func start(_ setup: MatchSetup) {
        start(Game(setup: setup))
    }

    private func start(_ newGame: Game) {
        suspend()
        if persist(newGame) {
            game = newGame
            inMatch = true
            updateMusic()
            playSound(.start)
        }
    }

    func removePlayer(_ seat: Seat) {
        settleAnimation()
        guard var next = game, next.removePlayer(seat), persist(next) else { return }
        game = next
    }

    func resume() {
        inMatch = game != nil
        updateMusic()
        if game?.phase == .finished { playSound(.victory) }
    }

    func saveAndExit() {
        // Persist the logical result of any in-flight roll or hop, never a partial animation.
        suspend()
        guard let current = game, persist(current) else { return }
        do {
            guard try store.load() == current else { throw MatchStore.StoreError.invalidGame }
            home()
        } catch {
            self.error = "Couldn’t verify the save. Your match is still open. Please try again."
        }
    }

    func home() {
        suspend()
        inMatch = false
        updateMusic()
    }

    func suspend() {
        settleAnimation()
        if soundEnabled { audio.stopEffects() }
    }

    func toggleSound() {
        soundEnabled.toggle()
        defaults.set(soundEnabled, forKey: "match.sound")
        if !soundEnabled { audio.stopEffects() }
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

    func updateMotion(tokenSpeed: Double? = nil, ringSpeed: Double? = nil, slide: Bool? = nil) {
        let current = motionPreferences
        motionPreferences = MotionPreferences(tokenSpeed: tokenSpeed ?? current.tokenSpeed,
                                              ringSpeed: ringSpeed ?? current.ringSpeed,
                                              slide: slide ?? current.slide)
        defaults.set(motionPreferences.tokenSpeed, forKey: "motion.token")
        defaults.set(motionPreferences.ringSpeed, forKey: "motion.ring")
        defaults.set(motionPreferences.slide, forKey: "motion.slide")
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

        let moved = zip(previous.tokens, next.tokens).first {
            $0.0.seat == previous.turn && $0.0.position != $0.1.position
        }
        let safeLanding = moved.map { before, after in
            before.position != .yard && Board.trackIndex(for: after).map(Board.safeSquares.contains) == true
        } ?? false
        if reduceMotion {
            if roll != nil { playSound(.dice) }
            if safeLanding { playSound(.safe) }
            present(next, event)
            return
        }
        let settings = motionPreferences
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
                        try await Task.sleep(for: .milliseconds(48))
                    }
                    visibleRoll = roll
                    rollFrame = nil
                }
                if let moved {
                    let entering = moved.0.position == .yard
                    var start = PinPose(token: moved.0, game: previous)
                    let turns = 3 - previous.setup.firstSeat.rawValue
                    // Anchor the whole roll to one clock, so late frames do not stretch each step.
                    var deadline = ContinuousClock.now
                    for (index, point) in path.enumerated() {
                        // Land in the exact slot the committed game will draw, even on a stack.
                        let end = index == path.count - 1
                            ? PinPose(token: moved.1, game: next)
                            : PinPose(point: point, turns: turns)
                        let step = TokenStep(start: start, end: end, entering: entering, preferences: settings)
                        movingToken = MovingToken(id: moved.0.id, step: step, started: deadline)
                        deadline = deadline.advanced(by: .seconds(step.duration))
                        if !entering { playSound(.step) }
                        try await Task.sleep(until: deadline, clock: .continuous)
                        start = end
                    }
                    if safeLanding { playSound(.safe) }
                    if let pair = zip(previous.tokens, next.tokens).first(where: {
                        $0.0.seat != previous.turn && $0.0.position != .yard && $0.1.position == .yard
                    }), let retreat = TokenStep(returning: pair.0, in: previous, preferences: settings) {
                        // Use the committed attacker while the victim runs back. No second implicit move.
                        game = next
                        let began = ContinuousClock.now
                        movingToken = MovingToken(id: pair.0.id, step: retreat, started: began)
                        playSound(.capture)
                        try await Task.sleep(until: began.advanced(by: .seconds(retreat.duration)), clock: .continuous)
                        #if DEBUG
                        if recordDemoAudio, case let .moving(distance) = pair.0.position {
                            let elapsed = began.duration(to: .now).components
                            let seconds = Double(elapsed.seconds) + Double(elapsed.attoseconds) / 1e18
                            print("LUDO_RETURN", distance, retreat.duration, seconds)
                            recordCue("return-" + String(distance) + "-" + String(seconds))
                        }
                        #endif
                    } else if event == .finished {
                        movingToken = nil
                        showingRank = true
                        game = next
                        playSound(.home)
                        try await Task.sleep(for: .milliseconds(1750))
                    }
                } else if event == .passed {
                    try await Task.sleep(for: .milliseconds(500))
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
        showingRank = false
        movingToken = nil
        rollFrame = nil
        visibleRoll = nil
        animating = false
        present(next, event)
    }

    private func present(_ next: Game, _ event: GameEvent) {
        let alreadyDisplayed = game == next
        game = next
        switch event {
        case .moved(captured: true, reachedHome: _):
            if !alreadyDisplayed { playSound(.capture) }
        case .moved(captured: false, reachedHome: true), .placed: playSound(.home)
        case .finished:
            if !alreadyDisplayed { playSound(.home) }
            if next.setup.computers.count == next.setup.seats.count - 1 {
                if next.standings.last == next.setup.firstSeat { losses += 1 } else { wins += 1 }
                defaults.set(wins, forKey: "stats.wins")
                defaults.set(losses, forKey: "stats.losses")
            }
            playSound(.victory)
        default: break
        }
    }

    #if DEBUG
    private func recordCue(_ name: String) {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("gameplay-cues.txt")
        if !FileManager.default.fileExists(atPath: file.path) {
            FileManager.default.createFile(atPath: file.path, contents: nil)
        }
        if let stream = try? FileHandle(forWritingTo: file) {
            defer { try? stream.close() }
            _ = try? stream.seekToEnd()
            try? stream.write(contentsOf: Data("\(Date().timeIntervalSince1970) \(name)\n".utf8))
        }
    }
    #endif

    private func playSound(_ effect: MatchAudio.Effect) {
        guard soundEnabled else { return }
        #if DEBUG
        if recordDemoAudio { recordCue(effect.rawValue) }
        #endif
        audio.play(effect)
    }
}

@MainActor
private final class MatchAudio {
    enum Effect: String, CaseIterable {
        case start, dice, step, capture, home, victory, safe, click, music
    }

    private var players: [Effect: AVAudioPlayer] = [:]

    init() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
        for effect in Effect.allCases {
            guard let data = NSDataAsset(name: "match-sound-\(effect.rawValue)")?.data,
                  let player = try? AVAudioPlayer(data: data) else { continue }
            player.numberOfLoops = (effect == .music || effect == .victory) ? -1 : 0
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

    func startMusic() {
        guard let player = players[.music], !player.isPlaying else { return }
        player.play()
    }

    func stopMusic() { players[.music]?.pause() }

    func stopEffects() {
        for (effect, player) in players where effect != .music { player.stop() }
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
                    if game.phase == .finished && !session.showingRank {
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
        .foregroundStyle(.white)
        .onChange(of: phase, initial: true) { _, newPhase in
            session.setForeground(newPhase == .active)
        }
        .alert("Ludo", isPresented: Binding(
            get: { session.error != nil },
            set: { if !$0 { session.error = nil } }
        )) {
            Button("OK", role: .cancel) { session.error = nil }
        } message: {
            Text(session.error ?? "")
        }
    }
}
