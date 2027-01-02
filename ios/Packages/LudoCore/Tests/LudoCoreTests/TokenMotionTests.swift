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
        #expect(settings.ringPeriod == 1.0)
        let ring = MotionPreferences(ringSpeed: speed)
        #expect(ring.ringPeriod == 1.0 / speed)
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
        for distance in 0...50 {
            game.tokens[0].position = .moving(distance)
            let step = try #require(TokenStep(returning: game.tokens[0], in: game,
                                              preferences: MotionPreferences(tokenSpeed: 2)))
            #expect(abs(step.duration - (Double(distance) * 0.034 + 0.530) / 2) < 1e-10)
            #expect(step.pose(elapsed: 0) == PinPose(token: game.tokens[0], game: game))
            #expect(step.pose(elapsed: Double(distance) * 0.034 / 2) == PinPose(point: Board.track[seat.rawValue * 13],
                                                        turns: 3 - seat.rawValue))
            #expect(step.pose(elapsed: step.duration) == yard)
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
    @Test func touchingChoicesUseFullPinsAndIndividualRings() {
        var game = Game.neighborTestMatch(stacked: false)
        #expect(game.isValidSnapshot)
        #expect(game.roll(2) == .choose)
        let lower = PinPose(token: game.tokens[4], game: game)
        let upper = PinPose(token: game.tokens[5], game: game)
        #expect(lower.y == upper.y + 1)
        #expect(lower.depth(selected: true, hasSelection: true, index: 0)
              > upper.depth(selected: false, hasSelection: true, index: 15))
        for pin in game.legalMoves {
            let pose = PinPose(token: pin, game: game)
            #expect(pose.size == 0.745)
            #expect(abs(PinPose.ringDiameter * 0.44 - 0.475) < 0.001)
        }
        var pair = Game.neighborTestMatch(stacked: true)
        let first = PinPose(token: pair.tokens[5], game: pair)
        #expect(pair.roll(2) == .choose)
        let left = PinPose(token: pair.tokens[5], game: pair)
        let right = PinPose(token: pair.tokens[6], game: pair)
        #expect(left.size > first.size && left.size == 0.745)
        #expect(abs(right.x - left.x - 0.40) < 0.001)
        #expect(left.touchScore(x: left.x, y: left.y - 0.52, disc: false)
                < right.touchScore(x: left.x, y: left.y - 0.52, disc: false))
        #expect(PinPose(token: pair.tokens[6], game: pair).x > first.x)
        #expect(PinPose(token: pair.tokens[7], game: pair).size == 0.745)
    }

    @Test func allCrowdedPinCentersAreDistinctTargets() {
        for turns in 0..<4 {
            for count in 2...4 {
                let pins = (0..<count).map {
                    PinPose(point: Board.track[13], turns: turns, index: $0, count: count,
                            selected: true, activeCount: count, activeIndex: $0)
                }
                for (index, pin) in pins.enumerated() {
                    for disc in [true, false] {
                        let scores = pins.map { $0.touchScore(x: pin.x, y: pin.y - (disc ? 0 : 0.66), disc: disc) }
                        #expect(scores.firstIndex(of: scores.min()!) == index)
                    }
                }
            }
        }
    }

    @Test func selectedPinComesForwardBeforeCapture() {
        var game = Game.captureTestMatch()
        #expect(game.isValidSnapshot)
        let blue = game.tokens[0], green = game.tokens[8]
        let small = PinPose(token: blue, game: game)
        #expect(small.size == 0.745 * 0.67)
        #expect(game.roll(3) == .choose)
        let front = PinPose(token: blue, game: game)
        #expect(front.x == small.x && front.y == small.y && front.size == 0.745)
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
    @Test func measuredCapturesStayWithinOneVideoFrame() throws {
        var game = Game(setup: MatchSetup(playerCount: 4, mode: .classic, firstSeat: .indigo))
        for (distance, frames) in [(6, 22), (17, 34), (19, 36), (33, 49), (35, 52)] {
            game.tokens[4].position = .moving(distance)
            let step = try #require(TokenStep(returning: game.tokens[4], in: game, preferences: .init()))
            #expect(abs(step.duration * 30 - Double(frames)) < 1)
            for index in 0...distance {
                let expected = PinPose(point: Board.track[distance - index], turns: 0)
                let pose = step.pose(elapsed: Double(index) * 0.034)
                #expect(abs(expected.x - pose.x) + abs(expected.y - pose.y) < 1e-8)
            }
        }
    }

    @Test func sharedSquaresAndDepthFollowRotatedBoard() {
        let points = Board.track + Seat.allCases.flatMap { Board.lane(for: $0) }
        for turns in 0...3 {
            let centers = points.map { PinPose(point: $0, turns: turns) }
            var checked = 0
            for top in centers {
                for below in centers where below.x == top.x && below.y == top.y + 1 {
                    #expect(top.depth(selected: false, hasSelection: false, index: 15)
                          < below.depth(selected: false, hasSelection: false, index: 0))
                    checked += 1
                }
            }
            #expect(checked == 56)
            for square in Board.safeSquares {
                for count in 2...4 {
                    let pins = (0..<count).map { PinPose(point: Board.track[square], turns: turns,
                                                          index: $0, count: count) }
                    let horizontal = abs(centers[square].y - 7.5) > abs(centers[square].x - 7.5)
                    #expect(Set(pins.map(\.x)).count == (horizontal ? count : 1))
                    #expect(Set(pins.map(\.y)).count == (horizontal ? 1 : count))
                }
            }
        }
    }
}
