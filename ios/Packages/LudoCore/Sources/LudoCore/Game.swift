import Foundation

public enum MatchMode: String, CaseIterable, Codable, Sendable {
    case classic, oneTokenOut

    public var title: String { self == .classic ? "Classic" : "1 Token Out" }
}

public struct MatchSetup: Codable, Equatable, Sendable {
    public let names: [String]
    public let mode: MatchMode

    public var seats: [Seat] {
        names.count == 2 ? [.coral, .gold] : Array(Seat.allCases.prefix(names.count))
    }

    public init(playerCount: Int, mode: MatchMode, names: [String] = []) {
        let count = min(4, max(2, playerCount))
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
    public static func finishingTestMatch() -> Game {
        var game = Game(setup: MatchSetup(playerCount: 2, mode: .classic))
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

    public init(setup: MatchSetup) {
        self.setup = setup
        turn = setup.seats[0]
        phase = .roll
        standings = []
        tokens = setup.seats.flatMap { seat in
            (0..<4).map { slot in
                Token(seat: seat, slot: slot,
                      position: setup.mode == .oneTokenOut && slot == 0 ? .moving(0) : .yard)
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
               $0.seat != turn && Board.trackIndex(for: $0) == square
           }) {
            tokens[opponent].position = .yard
            captured = true
        }
        let reachedHome = destination == .home
        phase = .roll
        if reachedHome && tokens.filter({ $0.seat == turn }).allSatisfy({ $0.position == .home }) {
            let player = turn
            standings.append(player)
            let remaining = setup.seats.filter { !standings.contains($0) }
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
        turn = rotated.first { !standings.contains($0) }!
        phase = .roll
    }

    var isValidSnapshot: Bool {
        guard (2...4).contains(setup.names.count), setup.names.allSatisfy({ !$0.isEmpty && $0.count <= 24 }),
              setup.seats.contains(turn), Set(standings).count == standings.count,
              standings.allSatisfy(setup.seats.contains),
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
        let finishers = phase == .finished ? Array(standings.dropLast()) : standings
        let homeSeats = setup.seats.filter { seat in
            tokens.filter { $0.seat == seat }.allSatisfy { $0.position == .home }
        }
        guard Set(finishers) == Set(homeSeats) else { return false }
        switch phase {
        case .finished:
            return standings.count == setup.seats.count && finishers.last == turn
        case .roll:
            return standings.count < setup.seats.count - 1 && !standings.contains(turn)
        case let .choose(roll):
            return (1...6).contains(roll) && roll == lastRoll && !legalMoves.isEmpty &&
                standings.count < setup.seats.count - 1 && !standings.contains(turn)
        }
    }
}
