import Foundation
import Testing
@testable import LudoCore

struct GameTests {
    @Test(arguments: [2, 3, 4], MatchMode.allCases)
    func setupCreatesExactlyFourTokensPerActivePlayer(count: Int, mode: MatchMode) {
        let game = Game(setup: MatchSetup(playerCount: count, mode: mode))
        #expect(game.tokens.count == count * 4)
        #expect(Set(game.tokens.map(\.seat)) == Set(game.setup.seats))
        for seat in game.setup.seats {
            let pieces = game.tokens.filter { $0.seat == seat }
            if mode == .oneTokenOut {
                #expect(pieces.filter { $0.position == .yard }.count == 3)
                #expect(Board.trackIndex(for: pieces[0]) == seat.rawValue * 13)
            } else {
                #expect(pieces.allSatisfy { $0.position == .yard })
            }
        }
    }

    @Test func boardTrackHasUniqueSquaresAndPrivateLanes() {
        #expect(Set(Board.track).count == 52)
        #expect(Board.safeSquares == [0, 8, 13, 21, 26, 34, 39, 47])
        for seat in Seat.allCases {
            #expect(Set(Board.lane(for: seat)).isDisjoint(with: Board.track))
            for index in Board.track.indices {
                let next = Board.track[(index + 1) % Board.track.count]
                let point = Board.track[index]
                #expect(abs(point.row - next.row) <= 1 && abs(point.column - next.column) <= 1)
            }
        }
    }

    @Test func invalidRollsAndUnavailableChoicesLeaveStateIntact() {
        var game = makeGame()
        let initial = game
        #expect(game.roll(0) == nil)
        #expect(game.roll(7) == nil)
        #expect(game.move("0-0") == nil)
        #expect(game == initial)
        #expect(game.roll(6) == .choose)
        let pending = game
        #expect(game.move("2-0") == nil)
        #expect(game.roll(4) == nil)
        #expect(game == pending)
    }

    @Test func noMovePassesToTheNextActiveSeatAndWraps() {
        var game = makeGame()
        #expect(game.roll(5) == .passed)
        #expect(game.turn == .gold)
        #expect(game.roll(1) == .passed)
        #expect(game.turn == .coral)
    }

    @Test func yardExitKeepsTurnAndResolvesChoiceOnce() {
        var game = makeGame()
        #expect(game.roll(6) == .choose)
        #expect(game.legalMoves.count == 4)
        #expect(game.move("0-1") == .moved(captured: false, reachedHome: false))
        #expect(game.tokens[1].position == .moving(0))
        #expect(game.turn == .coral)
        #expect(game.move("0-1") == nil)
    }

    @Test func openingTokenCanMakeAForcedMove() {
        var game = makeGame(mode: .oneTokenOut)
        #expect(game.roll(4) == .moved(captured: false, reachedHome: false))
        #expect(game.tokens[0].position == .moving(4))
        #expect(game.turn == .gold)
    }

    @Test func sixWithoutALegalMoveStillPasses() {
        var game = makeGame()
        for index in 0..<4 { game.tokens[index].position = .moving(52) }
        #expect(game.roll(6) == .passed)
        #expect(game.turn == .gold)
    }

    @Test func trackWrapAndExactHomeEntryWorkForEachSeat() {
        for seat in Seat.allCases {
            var game = makeGame(count: 4)
            game.turn = seat
            let index = seat.rawValue * 4
            game.tokens[index].position = .moving(50)
            #expect(game.roll(1) == .moved(captured: false, reachedHome: false))
            #expect(Board.point(for: game.tokens[index]) == Board.lane(for: seat)[0])
        }
        var game = makeGame(count: 4)
        game.turn = .indigo
        game.tokens[12].position = .moving(12)
        _ = game.roll(1)
        #expect(Board.trackIndex(for: game.tokens[12]) == 0)
    }

    @Test func animationFollowsTrackCornersAndHomeLaneInOrder() {
        let start = Token(seat: .coral, slot: 0, position: .moving(3))
        let corner = Token(seat: .coral, slot: 0, position: .moving(6))
        #expect(Board.movementPath(from: start, to: corner) == Array(Board.track[4...6]))
        let approach = Token(seat: .coral, slot: 0, position: .moving(50))
        let finished = Token(seat: .coral, slot: 0, position: .home)
        #expect(Board.movementPath(from: approach, to: finished) == Board.lane(for: .coral))
        let yard = Token(seat: .coral, slot: 0, position: .yard)
        #expect(Board.movementPath(from: start, to: yard) == [Board.point(for: yard)])
    }

    @Test func overshootingHomePassesAndExactFinishGivesOneExtraRoll() {
        var game = makeGame()
        game.tokens[0].position = .moving(54)
        #expect(game.roll(3) == .passed)
        #expect(game.roll(4) == .passed)
        #expect(game.roll(2) == .moved(captured: false, reachedHome: true))
        #expect(game.tokens[0].position == .home)
        #expect(game.turn == .coral)
        #expect(game.roll(6) == .choose)
        #expect(!game.legalMoves.contains { $0.id == "0-0" })
    }

    @Test func captureReturnsTheOpponentToTheirYardAndKeepsTheTurn() {
        var game = makeGame()
        game.tokens[0].position = .moving(26)
        game.tokens[4].position = .moving(1)
        #expect(game.roll(1) == .moved(captured: true, reachedHome: false))
        #expect(game.tokens[4].position == .yard)
        #expect(game.turn == .coral)
    }

    @Test func safeSquaresProtectOpponents() {
        var game = makeGame()
        game.tokens[0].position = .moving(25)
        game.tokens[4].position = .moving(0)
        #expect(game.roll(1) == .moved(captured: false, reachedHome: false))
        #expect(game.tokens[4].position == .moving(0))
        #expect(game.turn == .gold)
    }

    @Test func rankingsSkipFinishedPlayersAndRecordTheLastPlace() {
        var game = makeGame(count: 3)
        for index in [0, 1, 2, 4, 5, 6] { game.tokens[index].position = .home }
        game.tokens[3].position = .moving(55)
        game.tokens[7].position = .moving(55)
        #expect(game.roll(1) == .placed(.coral))
        #expect(game.turn == .jade)
        #expect(game.roll(1) == .finished)
        #expect(game.standings == [.coral, .jade, .gold])
        #expect(game.isValidSnapshot)
        #expect(game.roll(6) == nil)
        #expect(game.move("2-0") == nil)
        #expect(Game(setup: game.setup).standings.isEmpty)
    }

    @Test(arguments: MatchMode.allCases)
    func seededMatchesFinishAndMaintainValidState(mode: MatchMode) {
        var game = makeGame(count: 4, mode: mode)
        var random = SeededRandom(seed: 9876)
        for action in 0..<5000 where game.phase != .finished {
            if game.phase == .roll {
                #expect(game.roll(Int.random(in: 1...6, using: &random)) != nil)
            }
            if let token = game.legalMoves.randomElement(using: &random) {
                #expect(game.move(token.id) != nil)
            }
            #expect(game.isValidSnapshot, "Seed 9876, action \(action)")
        }
        #expect(game.phase == .finished)
        #expect(Set(game.standings) == Set(game.setup.seats))
    }

    @Test func quickStartsTwoTokensAndFirstHomePlacesPlayer() {
        var game = Game(setup: MatchSetup(playerCount: 2, mode: .classic, rules: .quick, firstSeat: .indigo))
        #expect(game.setup.seats == [.indigo, .jade])
        #expect(game.tokens.filter { $0.position == .moving(0) }.count == 4)
        game.tokens[0].position = .moving(55)
        #expect(game.roll(1) == .choose)
        #expect(game.move(game.tokens[0].id) == .finished)
        #expect(game.isValidSnapshot)
    }

    @Test func teammatesShareUnsafeSquaresAndWinTogether() {
        var game = Game(setup: MatchSetup(playerCount: 4, mode: .classic, rules: .team))
        game.tokens[0].position = .moving(26)
        game.tokens[8].position = .moving(1)
        #expect(game.roll(1) == .moved(captured: false, reachedHome: false))
        #expect(game.tokens[8].position == .moving(1))
        for i in [0, 1, 2, 8, 9, 10] { game.tokens[i].position = .home }
        game.turn = .coral
        game.tokens[3].position = .moving(55)
        #expect(game.roll(1) == .placed(.coral))
        game.turn = .gold
        game.tokens[11].position = .moving(55)
        #expect(game.roll(1) == .finished)
        #expect(Set(game.standings.prefix(2)) == [.coral, .gold])
        #expect(game.isValidSnapshot)
    }

    @Test func computerChoosesCaptureBeforeMovingAnotherToken() {
        var game = Game(setup: MatchSetup(playerCount: 2, mode: .classic, computer: true))
        game.turn = .gold
        game.tokens[0].position = .moving(28)
        game.tokens[4].position = .moving(1)
        game.tokens[5].position = .moving(7)
        #expect(game.roll(1) == .choose)
        #expect(game.computerMove == game.tokens[4].id)
    }

    @Test(arguments: RuleSet.allCases, Seat.allCases)
    func fullMatchesSurviveSavesWithRotatedSeatsAndBots(rules: RuleSet, first: Seat) throws {
        let setup = MatchSetup(playerCount: 4, mode: .oneTokenOut, rules: rules, firstSeat: first,
                               botPlayers: [1, 2, 3], stylish: true)
        var game = Game(setup: setup)
        var dice = SeededRandom(seed: 56372)
        for turn in 0..<8000 where game.phase != .finished {
            game.roll(Int.random(in: 1...6, using: &dice))
            if !game.legalMoves.isEmpty {
                let choice = setup.computers.contains(game.turn) ? game.computerMove : game.legalMoves.first?.id
                game.move(try #require(choice))
            }
            #expect(game.isValidSnapshot)
            if turn.isMultiple(of: 80) {
                let copy = try JSONDecoder().decode(Game.self, from: JSONEncoder().encode(game))
                #expect(copy == game)
                game = copy
            }
        }
        #expect(game.phase == .finished)
        #expect(Set(game.standings) == Set(setup.seats))
    }

    @Test func removingTheCurrentPlayerClearsAChoiceAndPreservesAPlayableSave() {
        var game = makeGame(count: 3)
        #expect(game.roll(6) == .choose)
        let removed = game.removePlayer(.coral)
        #expect(removed)
        #expect(game.phase == .roll && game.turn == .jade && game.isValidSnapshot)
        let removedAgain = game.removePlayer(.jade)
        #expect(!removedAgain)
        for i in 4..<7 { game.tokens[i].position = .home }
        game.tokens[7].position = .moving(55)
        #expect(game.roll(1) == .finished)
        #expect(game.standings == [.jade, .gold] && game.isValidSnapshot)
    }

    @Test func previousSetupLoadsWithClassicRulesAndOriginalColors() throws {
        let bytes = Data(#"{"names":["P1","P2"],"mode":"classic"}"#.utf8)
        let setup = try JSONDecoder().decode(MatchSetup.self, from: bytes)
        #expect(setup.rules == .classic)
        #expect(setup.seats == [.coral, .gold])
        #expect(setup.computers.isEmpty)
    }

    private func makeGame(count: Int = 2, mode: MatchMode = .classic) -> Game {
        Game(setup: MatchSetup(playerCount: count, mode: mode))
    }
}

private struct SeededRandom: RandomNumberGenerator {
    var seed: UInt64

    mutating func next() -> UInt64 {
        seed = 2862933555777941757 &* seed &+ 3037000493
        return seed
    }
}
