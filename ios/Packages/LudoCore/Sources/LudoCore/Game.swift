import Foundation

public enum MatchMode: String, CaseIterable, Codable, Sendable {
    case classic, oneTokenOut

    public var title: String { self == .classic ? "Classic" : "1 Token Out" }
}

public enum RuleSet: String, CaseIterable, Codable, Sendable {
    case classic = "Classic", quick = "Quick", team = "Team Up"
}

public struct MatchSetup: Codable, Equatable, Sendable {
    public let names: [String]
    public let mode: MatchMode

    private let ruleSelection: RuleSet?
    private let botSeats: [Seat]?
    private let alternateTokens: Bool?
    private let computerSeat: Seat?
    private let firstColor: Seat?
    public var rules: RuleSet { ruleSelection ?? .classic }
    public var computers: [Seat] { botSeats ?? computerSeat.map { [$0] } ?? [] }
    public var stylish: Bool { alternateTokens ?? false }
    public var firstSeat: Seat { firstColor ?? .coral }

    public var seats: [Seat] {
        let offsets = names.count == 2 ? [0, 2] : Array(0..<names.count)
        return offsets.map { Seat.allCases[(firstSeat.rawValue + $0) % 4] }
    }

    public init(playerCount: Int, mode: MatchMode, names: [String] = [],
                rules: RuleSet = .classic, firstSeat: Seat = .coral, computer: Bool = false, botPlayers: Set<Int> = [],
                stylish: Bool = false) {
        let count = rules == .team ? 4 : min(4, max(2, playerCount))
        ruleSelection = rules
        firstColor = firstSeat
        computerSeat = nil
        alternateTokens = stylish
        botSeats = (1..<count).filter { computer || botPlayers.contains($0) }.map { index in
            Seat.allCases[(firstSeat.rawValue + (count == 2 ? 2 : index)) % 4]
        }
        self.names = (0..<count).map { index in
            let name = index < names.count ? names[index].trimmingCharacters(in: .whitespacesAndNewlines) : ""
            return name.isEmpty ? "Player \(index + 1)" : String(name.prefix(24))
        }
        self.mode = mode
    }

    public func name(for seat: Seat) -> String {
        seats.firstIndex(of: seat).map { names[$0] } ?? seat.title
    }
}

#if DEBUG
extension Game {
    public static func denseMatch(_ index: Int) -> Game {
        let cases = [[48, 47, 34, 35], [29, 28, 27, 26], [26, 26, 27, 27], [26, 26, 26, 27], [24, 25, 26, 27], [13, 14, 26, 27], [26, 26, 27, 28], [16, 15, 14, 13]]
        var game = Game(setup: MatchSetup(playerCount: 4, mode: .classic, firstSeat: .indigo))
        for (slot, step) in cases[index].enumerated() { game.tokens[slot].position = .moving(step) }
        if index == 5 {
            game.tokens[8].position = .moving(39)
            game.tokens[12].position = .moving(26)
            game.tokens[4].position = .moving(13)
            game.tokens[13].position = .moving(39)
        }
        if index == 6 {
            for i in 4...7 { game.tokens[i].position = .moving(13) }
        }
        return game
    }

    // Green slot 0 is below slot 1, reversing the default sibling paint order.
    public static func neighborTestMatch(stacked: Bool) -> Game {
        var game = Game(setup: MatchSetup(playerCount: 2, mode: .classic, firstSeat: .indigo))
        game.turn = .jade
        game.tokens[0].position = .moving(0)
        game.tokens[1].position = .moving(0)
        for (index, progress) in [1, 0, stacked ? 0 : 6, 7].enumerated() {
            game.tokens[4 + index].position = .moving(progress)
        }
        return game
    }

    /// Blue shares its start with green and can capture red in three steps.
    public static func captureTestMatch() -> Game {
        var game = Game(setup: MatchSetup(playerCount: 4, mode: .classic, firstSeat: .indigo))
        game.tokens[0].position = .moving(0)
        game.tokens[1].position = .moving(6)
        game.tokens[4].position = .moving(42)
        game.tokens[8].position = .moving(26)
        game.tokens[12].position = .moving(10)
        // Two perpendicular lines of three and a home-lane/track overlap.
        for (slot, progress) in [(5, 13), (9, 0), (13, 39), (6, 0), (10, 39), (14, 26),
                                 (15, 51), (11, 13)] {
            game.tokens[slot].position = .moving(progress)
        }
        return game
    }

    public static func returnTestMatch(distance: Int) -> Game {
        var game = Game(setup: MatchSetup(playerCount: 4, mode: .classic, firstSeat: .indigo))
        game.tokens[0].position = .moving(distance + 12)
        game.tokens[4].position = .moving(distance)
        return game
    }

    public static func rankedTestMatch() -> Game {
        var game = Game(setup: MatchSetup(playerCount: 4, mode: .classic, firstSeat: .indigo))
        for index in 8..<16 { game.tokens[index].position = .home }
        game.standings = [.gold, .jade]
        for index in 0..<3 { game.tokens[index].position = .home }
        game.tokens[3].position = .moving(55)
        game.tokens[4].position = .moving(31)
        return game
    }

    public static func finishingTestMatch() -> Game {
        var game = Game(setup: MatchSetup(playerCount: 2, mode: .classic, firstSeat: .indigo))
        for index in 0..<3 { game.tokens[index].position = .home }
        game.tokens[3].position = .moving(55)
        return game
    }
}
#endif

public struct Token: Codable, Equatable, Identifiable, Sendable {
    public enum Position: Codable, Equatable, Sendable {
        case yard, moving(Int), home
    }

    public let seat: Seat
    public let slot: Int
    public internal(set) var position: Position
    public var id: String { "\(seat.rawValue)-\(slot)" }
}

public enum TurnPhase: Codable, Equatable, Sendable {
    case roll, choose(Int), finished
}

public enum GameEvent: Equatable, Sendable {
    case choose
    case passed
    case moved(captured: Bool, reachedHome: Bool)
    case placed(Seat)
    case finished
}

public struct Game: Codable, Equatable, Sendable {
    public let setup: MatchSetup
    public internal(set) var tokens: [Token]
    public internal(set) var turn: Seat
    public internal(set) var phase: TurnPhase
    public internal(set) var standings: [Seat]
    public internal(set) var lastRoll: Int?
    private var withdrawn: [Seat]?
    public var playingSeats: [Seat] { setup.seats.filter { !(withdrawn ?? []).contains($0) } }
    public var canRemovePlayer: Bool { playingSeats.count > 2 && standings.isEmpty && phase != .finished }

    public mutating func removePlayer(_ seat: Seat) -> Bool {
        guard canRemovePlayer, playingSeats.contains(seat) else { return false }
        withdrawn = (withdrawn ?? []) + [seat]
        if turn == seat { advance() }
        return true
    }

    public init(setup: MatchSetup) {
        self.setup = setup
        turn = setup.seats[0]
        phase = .roll
        standings = []
        tokens = setup.seats.flatMap { seat in
            (0..<4).map { slot in
                Token(seat: seat, slot: slot,
                      position: slot < (setup.rules == .quick ? 2 : setup.mode == .oneTokenOut ? 1 : 0) ? .moving(0) : .yard)
            }
        }
    }

    public var legalMoves: [Token] {
        guard case let .choose(roll) = phase else { return [] }
        return movableTokens(roll)
    }

    @discardableResult
    public mutating func roll(_ value: Int) -> GameEvent? {
        guard phase == .roll, (1...6).contains(value) else { return nil }
        lastRoll = value
        let moves = movableTokens(value)
        guard let first = moves.first else {
            advance()
            return .passed
        }
        phase = .choose(value)
        if moves.count == 1 ||
            (first.position != .yard && moves.allSatisfy { $0.position == first.position }) {
            return move(first.id)
        }
        return .choose
    }

    @discardableResult
    public mutating func move(_ tokenID: Token.ID) -> GameEvent? {
        guard case let .choose(roll) = phase,
              let index = tokens.firstIndex(where: { $0.id == tokenID && $0.seat == turn }),
              let destination = destination(for: tokens[index], roll: roll) else { return nil }
        tokens[index].position = destination

        var captured = false
        if let square = Board.trackIndex(for: tokens[index]), !Board.safeSquares.contains(square),
           let opponent = tokens.firstIndex(where: {
               canCapture($0.seat) && Board.trackIndex(for: $0) == square
           }) {
            tokens[opponent].position = .yard
            captured = true
        }
        let reachedHome = destination == .home
        phase = .roll
        if reachedHome && hasFinished(turn) {
            let player = turn
            standings.append(player)
            let remaining = playingSeats.filter { !standings.contains($0) }
            if setup.rules == .team && (standings.contains(teammate(of: player)) || remaining.count == 1) {
                let winners = [player, teammate(of: player)].filter(playingSeats.contains)
                standings = winners + playingSeats.filter { !winners.contains($0) }
                phase = .finished
                return .finished
            }
            if remaining.count == 1 {
                standings.append(remaining[0])
                phase = .finished
                return .finished
            }
            advance()
            return .placed(player)
        }
        if roll != 6 && !captured && !reachedHome {
            advance()
        }
        return .moved(captured: captured, reachedHome: reachedHome)
    }

    private func teammate(of seat: Seat) -> Seat {
        Seat.allCases[(seat.rawValue + 2) % 4]
    }

    private func canCapture(_ seat: Seat) -> Bool {
        playingSeats.contains(seat) && seat != turn && (setup.rules != .team || seat != teammate(of: turn))
    }

    private func hasFinished(_ seat: Seat) -> Bool {
        tokens.filter { $0.seat == seat && $0.position == .home }.count >= (setup.rules == .quick ? 1 : 4)
    }

    public var computerMove: Token.ID? {
        guard setup.computers.contains(turn), case let .choose(roll) = phase else { return nil }
        var best: Token?
        var bestScore = (-1, -1)
        for token in legalMoves {
            var score = (1, 0)
            if case let .moving(progress) = token.position {
                let square = (turn.rawValue * 13 + progress + roll) % 52
                if progress + roll >= Board.homeEntry { score = (2, progress) }
                else if Board.safeSquares.contains(square) { score = (3, progress) }
                else {
                    let victims = tokens.compactMap { other -> Int? in
                        guard canCapture(other.seat), Board.trackIndex(for: other) == square,
                              case let .moving(distance) = other.position else { return nil }
                        return distance
                    }
                    score = victims.max().map { (4, $0) } ?? (0, progress)
                }
            }
            if score > bestScore { bestScore = score; best = token }
        }
        return best?.id
    }

    private func movableTokens(_ roll: Int) -> [Token] {
        tokens.filter { $0.seat == turn && destination(for: $0, roll: roll) != nil }
    }

    private func destination(for token: Token, roll: Int) -> Token.Position? {
        switch token.position {
        case .yard:
            return roll == 6 ? .moving(0) : nil
        case let .moving(progress):
            let next = progress + roll
            if next == Board.finish { return .home }
            return next < Board.finish ? .moving(next) : nil
        case .home:
            return nil
        }
    }

    private mutating func advance() {
        let order = setup.seats
        let index = order.firstIndex(of: turn)!
        let rotated = Array(order[(index + 1)...]) + Array(order[...index])
        turn = rotated.first { playingSeats.contains($0) && !standings.contains($0) }!
        phase = .roll
    }

    var isValidSnapshot: Bool {
        guard (2...4).contains(setup.names.count), setup.names.allSatisfy({ !$0.isEmpty && $0.count <= 24 }),
              playingSeats.count >= 2, playingSeats.contains(turn), Set(standings).count == standings.count,
              standings.allSatisfy(playingSeats.contains),
              lastRoll.map({ (1...6).contains($0) }) ?? true else { return false }
        let expected = Set(setup.seats.flatMap { seat in
            (0..<4).map { "\(seat.rawValue)-\($0)" }
        })
        guard Set(tokens.map(\.id)) == expected, tokens.count == expected.count else { return false }
        guard tokens.allSatisfy({ token in
            if case let .moving(progress) = token.position {
                return (0..<Board.finish).contains(progress)
            }
            return true
        }) else { return false }
        if phase == .finished && setup.rules == .team {
            guard Set(standings) == Set(playingSeats), standings.first == turn, hasFinished(turn) else { return false }
            return hasFinished(teammate(of: turn)) || playingSeats.filter({ !hasFinished($0) }).count == 1
        }
        let finishers = phase == .finished ? Array(standings.dropLast()) : standings
        let homeSeats = playingSeats.filter(hasFinished)
        guard Set(finishers) == Set(homeSeats) else { return false }
        switch phase {
        case .finished:
            return standings.count == playingSeats.count && finishers.last == turn
        case .roll:
            return standings.count < playingSeats.count - 1 && !standings.contains(turn)
        case let .choose(roll):
            return (1...6).contains(roll) && roll == lastRoll && !legalMoves.isEmpty &&
                standings.count < playingSeats.count - 1 && !standings.contains(turn)
        }
    }
}
