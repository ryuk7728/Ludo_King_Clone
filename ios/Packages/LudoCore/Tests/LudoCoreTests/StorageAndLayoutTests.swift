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

    @Test func adjustmentAddsEqualMarginsAndFitsBothDicePanels() {
        let normal = BoardLayout(width: 402, height: 640, panelHeight: 128, preferences: .defaults)
        #expect(normal.side == 386)
        #expect(normal.offset == 0)
        for position in [-1.0, 1] {
            let prefs = BoardPreferences(vertical: position, padding: 30)
            let layout = BoardLayout(width: 402, height: 640, panelHeight: 128, preferences: prefs)
            #expect(layout.side == 342)
            #expect(layout.offset == position * 85)
            #expect(abs(layout.offset) + (layout.side + 128) / 2 <= 320)
        }
    }

    @Test func smallAreaKeepsTheBoardSquareAndClampsOffset() {
        let layout = BoardLayout(width: 320, height: 320, panelHeight: 128,
                                 preferences: BoardPreferences(vertical: -2, padding: 100))
        #expect(layout.side == 192)
        #expect(layout.offset == 0)
        #expect(BoardPreferences(vertical: .nan, padding: .infinity) == .defaults)
    }

    private func withStore(_ exercise: (MatchStore) throws -> Void) throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        try exercise(MatchStore(file: directory.appendingPathComponent("match.json")))
    }
}
