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
