import Foundation
import Testing
@testable import LudoCore

struct TokenMotionTests {
    @Test(arguments: Seat.allCases)
    func continuousFromYardThroughFinish(seat: Seat) {
        var game = Game(setup: MatchSetup(playerCount: 2, mode: .classic, firstSeat: seat))
        var start = PinPose(token: game.tokens[0], game: game)
        for progress in 0...Board.finish {
            game.tokens[0].position = progress == Board.finish ? .home : .moving(progress)
            let end = PinPose(token: game.tokens[0], game: game)
            let step = TokenStep(start: start, end: end, entering: progress == 0)
            #expect(step.duration == 0.25)
            #expect(step.pose(elapsed: 0) == start)
            var last = start
            for tick in 1...12 {
                let pose = step.pose(elapsed: step.duration * Double(tick) / 12)
                #expect(abs(pose.x - end.x) <= abs(last.x - end.x))
                #expect(pose.y >= min(start.y, end.y) - 0.10)
                #expect(pose.y <= max(start.y, end.y))
                if progress == 0 { #expect(pose.size == start.size) }
                else if tick <= 6 { #expect(pose.size >= last.size) }
                else { #expect(pose.size <= last.size) }
                last = pose
            }
            #expect(last == end)
            #expect(step.pose(elapsed: step.duration + 0.3) == end)
            start = end
        }
    }

    @Test func landingOnStackMatchesCommittedSlot() {
        var game = Game(setup: MatchSetup(playerCount: 2, mode: .oneTokenOut))
        let start = PinPose(token: game.tokens[1], game: game)
        game.tokens[1].position = .moving(0)
        let end = PinPose(token: game.tokens[1], game: game)
        let step = TokenStep(start: start, end: end, entering: true)
        let still = PinPose(point: Board.point(for: game.tokens[1]), turns: 3, index: 1, count: 2)
        #expect(step.pose(elapsed: 0.4) == still)
        #expect(step.pose(elapsed: 0.8) == still)
    }

    @Test(arguments: 50...200)
    func speedControlsAreIndependent(percent: Int) {
        let speed = Double(percent) / 100
        let a = PinPose(point: BoardPoint(1, 1), turns: 0)
        let b = PinPose(point: BoardPoint(1, 2), turns: 0)
        let settings = MotionPreferences(tokenSpeed: speed, slide: true)
        #expect(settings.tokenSpeed == speed)
        let step = TokenStep(start: a, end: b, entering: false, preferences: settings)
        #expect(step.duration == 0.25 / speed)
        #expect(step.pose(elapsed: step.duration / 2).size == a.size)
        #expect(step.pose(elapsed: step.duration) == b)
        #expect(TokenStep(start: a, end: b, entering: true, preferences: settings).duration == 0.25 / speed)
        #expect(settings.ringPeriod == 0.9)
        let ring = MotionPreferences(ringSpeed: speed)
        #expect(ring.ringPeriod == 0.9 / speed)
        #expect(ring.tokenSpeed == 1)
        #expect(ring.selectionAngle(elapsed: -0.01) == 0)
        #expect(ring.selectionAngle(elapsed: ring.ringPeriod / 4) == -90)
        #expect(ring.selectionAngle(elapsed: ring.ringPeriod / 2) == -180)
        #expect(ring.selectionAngle(elapsed: ring.ringPeriod) == 0)
        #expect(abs(ring.selectionAngle(elapsed: 1.25 * ring.ringPeriod) + 90) < 0.00001)
        #expect(TokenStep(start: a, end: b, entering: false, preferences: ring).pose(elapsed: 0.1).size > a.size)
    }

    @Test func hopAndPartialRows() {
        let a = PinPose(point: BoardPoint(2, 2), turns: 0)
        let b = PinPose(point: BoardPoint(2, 3), turns: 0)
        let step = TokenStep(start: a, end: b, entering: false)
        let apex = step.pose(elapsed: step.duration / 2)
        #expect(apex.x == 3)
        #expect(apex.y == 2.42)
        #expect(apex.size == a.size * 1.44)
        for count in 1...16 {
            let group = (0..<count).map { PinPose(point: BoardPoint(2, 2), turns: 0, index: $0, count: count) }
            #expect(abs(group.reduce(0.0) { $0 + $1.x } / Double(count) - a.x) < 1e-10)
            #expect(group.allSatisfy { abs($0.x - a.x) + $0.size / 2 < 0.5 && abs($0.y - a.y) + $0.size / 2 < 0.5 })
        }
    }

    @Test(arguments: Seat.allCases)
    func captureRetracesTrackWithoutAnotherHop(seat: Seat) throws {
        var game = Game(setup: MatchSetup(playerCount: 4, mode: .classic, firstSeat: seat))
        let yard = PinPose(token: game.tokens[0], game: game)
        for distance in [1, 13, 25, 50] {
            game.tokens[0].position = .moving(distance)
            let step = try #require(TokenStep(returning: game.tokens[0], in: game,
                                              preferences: MotionPreferences(tokenSpeed: 2)))
            #expect(step.duration == 0.5)
            #expect(step.pose(elapsed: 0) == PinPose(token: game.tokens[0], game: game))
            #expect(step.pose(elapsed: 0.39) == PinPose(point: Board.track[seat.rawValue * 13],
                                                        turns: 3 - seat.rawValue))
            #expect(step.pose(elapsed: 0.5) == yard)
        }
        game.tokens[0].position = .home
        #expect(TokenStep(returning: game.tokens[0], in: game, preferences: MotionPreferences()) == nil)
    }

    @Test(arguments: Seat.allCases)
    func finishedPinsLineUpAcrossTheLane(seat: Seat) {
        var game = Game(setup: MatchSetup(playerCount: 4, mode: .classic, firstSeat: seat))
        for i in 0..<4 { game.tokens[i].position = .home }
        let pins = game.tokens.prefix(4).map { PinPose(token: $0, game: game) }
        #expect(pins.allSatisfy { $0.y == 8.5 && $0.size == 0.745 / 4 })
        #expect(pins.first!.x < 7.2 && pins.last!.x > 7.8)
    }

    #if DEBUG
    @Test func selectedPinComesForwardBeforeCapture() {
        var game = Game.captureTestMatch()
        #expect(game.isValidSnapshot)
        let blue = game.tokens[0], green = game.tokens[8]
        let small = PinPose(token: blue, game: game)
        #expect(small.size == 0.745 / 2)
        #expect(game.roll(3) == .choose)
        let front = PinPose(token: blue, game: game)
        #expect(front == PinPose(point: Board.point(for: blue), turns: 0))
        #expect(PinPose(token: green, game: game).size == small.size)
        #expect(game.move(blue.id) == .moved(captured: true, reachedHome: false))
        #expect(game.tokens[4].position == .yard)
        #expect(game.roll(5) == .choose)
        #expect(game.move(blue.id) == .moved(captured: false, reachedHome: false))
        #expect(Board.trackIndex(for: game.tokens[0]) == 47)
        #expect(Board.safeSquares.contains(47))
        #expect(game.turn == .coral)
        var last = Game.rankedTestMatch()
        #expect(last.isValidSnapshot)
        #expect(last.roll(1) == .finished)
        #expect(last.standings == [.gold, .jade, .indigo, .coral])
        #expect(last.isValidSnapshot)
    }
    #endif

    @Test func invalidSpeedsAreSafe() {
        #expect(MotionPreferences(tokenSpeed: -1).tokenSpeed == 0.5)
        #expect(MotionPreferences(ringSpeed: 99).ringSpeed == 2)
        #expect(MotionPreferences(ringSpeed: .nan).ringSpeed == 1)
    }
}
