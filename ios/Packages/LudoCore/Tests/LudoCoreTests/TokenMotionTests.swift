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
            #expect(step.duration == (progress == 0 ? 0.4 : 0.2))
            #expect(step.pose(elapsed: 0) == start)
            var last = start
            for tick in 1...Int(step.duration * 60) {
                let pose = step.pose(elapsed: Double(tick) / 60)
                #expect(abs(pose.x - end.x) <= abs(last.x - end.x))
                #expect(abs(pose.y - end.y) <= abs(last.y - end.y))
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
}
