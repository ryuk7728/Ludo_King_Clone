import Foundation
import Testing
@testable import LudoCore

struct StorageAndLayoutTests {
    @Test func pendingChoiceAndFinishedGameRoundTrip() throws {
        try withStore { store in
            #expect(try store.load() == nil)
            var game = Game(setup: MatchSetup(playerCount: 2, mode: .classic))
            _ = game.roll(6)
            try store.save(game)
            let loaded = try store.load()
            var restored = try #require(loaded)
            #expect(restored == game)
            #expect(restored.move("0-0") != nil)
            #expect(restored.move("0-0") == nil)

            for index in 0..<3 { restored.tokens[index].position = .home }
            restored.tokens[3].position = .moving(55)
            #expect(restored.roll(1) == .finished)
            try store.save(restored)
            #expect(try store.load() == restored)
        }
    }

    @Test func coldResumeKeepsModeNamesBotsAndTurn() throws {
        for rule in [RuleSet.classic, .quick, .team] {
            try withStore { store in
                let setup = MatchSetup(playerCount: 4, mode: .oneTokenOut,
                                       names: ["Sam", "Kai", "Noa", "Ali"], rules: rule,
                                       firstSeat: .indigo, botPlayers: [1, 3], stylish: true)
                var game = Game(setup: setup)
                if rule == .classic {
                    let removed = game.removePlayer(.jade)
                    #expect(removed)
                }
                #expect(game.roll(6) == .choose)
                try store.save(game)
                let afterRestart = MatchStore(file: store.file)
                let saved = try afterRestart.load()
                var loaded = try #require(saved)
                #expect(loaded == game)
                #expect(loaded.roll(1) == nil)
                #expect(loaded.move("3-2") != nil)
                #expect(loaded.turn == .indigo)
                #expect(loaded.phase == .roll)
                try afterRestart.save(loaded)
                #expect(try MatchStore(file: store.file).load() == loaded)
            }
        }
    }

    @Test func unwritableSaveReportsFailureAndLeavesOriginalIntact() throws {
        try withStore { store in
            let original = Game(setup: MatchSetup(playerCount: 2, mode: .classic))
            try store.save(original)
            let impossible = MatchStore(file: store.file.appendingPathComponent("blocked.json"))
            #expect(throws: (any Error).self) { try impossible.save(original) }
            #expect(try store.load() == original)
        }
    }

    @Test func invalidSnapshotCannotReplacePreviousSave() throws {
        try withStore { store in
            let game = Game(setup: MatchSetup(playerCount: 4, mode: .oneTokenOut))
            try store.save(game)
            var invalid = game
            invalid.tokens[0].position = .moving(100)
            #expect(throws: MatchStore.StoreError.invalidGame) { try store.save(invalid) }
            #expect(try store.load() == game)
        }
    }

    @Test func unsupportedAndCorruptSavesReportAnError() throws {
        try withStore { store in
            try Data(#"{"version":2}"#.utf8).write(to: store.file)
            #expect(throws: MatchStore.StoreError.unsupportedVersion) { try store.load() }
            try Data("invalid".utf8).write(to: store.file)
            #expect(throws: DecodingError.self) { try store.load() }
        }
    }

    @Test func iPhone17UsesTheWholeDicePanel() {
        let layout = MatchStage(width: 402, height: 778, preferences: .defaults)
        #expect(layout.side == 386)
        #expect(layout.centerY == 389)
        #expect(abs(layout.trayWidth / layout.side - 115.0 / 416) < 0.00001)
        #expect(layout.targetWidth == 127)
        #expect(layout.targetHeight == 70)
        #expect(layout.extraReach(20, top: true) == 20)
        #expect(layout.extraReach(48, top: false) == 48)
        #expect(layout.extraReach(0, top: false) == 0)
        #expect(BoardPreferences(vertical: .nan, padding: .infinity) == .defaults)
    }

    @Test(arguments: [320.0, 375, 390, 402, 430])
    func layoutExtremesKeepBothTargetsClearOfBoardAndMenu(width: Double) {
        let height = width * 1.85
        for padding in [4.0, 8, 36] {
            var previous = 0.0
            for vertical in [-1.0, 0, 1] {
                let stage = MatchStage(width: width, height: height,
                                       preferences: BoardPreferences(vertical: vertical, padding: padding))
                let outerExtent = stage.side / 2 + stage.gap + (stage.trayHeight + stage.targetHeight) / 2
                #expect(stage.centerY >= previous)
                #expect(stage.side <= width - 2 * min(padding, 30))
                #expect(stage.centerY - outerExtent >= 0)
                #expect(stage.centerY + outerExtent <= height - 46)
                #expect(stage.targetHeight >= 44)
                #expect(2 * (stage.targetWidth + stage.inset) < stage.side)
                #expect(stage.inset + 0.00001 >= (stage.targetWidth - stage.trayWidth) / 2)
                #expect(stage.gap + stage.trayHeight / 2 >= stage.targetHeight / 2)
                #expect(stage.centerY - outerExtent - stage.extraReach(48, top: true) >= -0.0001)
                #expect(stage.centerY + outerExtent + stage.extraReach(48, top: false) <= height - 60 + 0.0001)
                previous = stage.centerY
            }
        }
    }

    @Test func secondRollIsRejectedWhileChoosingAToken() {
        var game = Game(setup: MatchSetup(playerCount: 2, mode: .classic, firstSeat: .indigo))
        #expect(game.roll(6) == .choose)
        let waiting = game
        #expect(game.roll(3) == nil)
        #expect(game == waiting)
        #expect(game.move("3-0") != nil)
        #expect(game.turn == .indigo)
        #expect(game.roll(4) != nil)
        #expect(game.turn == .jade)
    }

    private func withStore(_ exercise: (MatchStore) throws -> Void) throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        try exercise(MatchStore(file: directory.appendingPathComponent("match.json")))
    }
}
