import Foundation

public enum Seat: Int, Codable, CaseIterable, Sendable {
    case coral, jade, gold, indigo

    public var title: String {
        switch self {
        case .coral: "Coral"
        case .jade: "Jade"
        case .gold: "Gold"
        case .indigo: "Indigo"
        }
    }
}

public struct BoardPoint: Hashable, Sendable {
    public let row: Double
    public let column: Double

    public init(_ row: Double, _ column: Double) {
        self.row = row
        self.column = column
    }

    func rotated(for seat: Seat) -> Self {
        (0..<seat.rawValue).reduce(self) { point, _ in
            BoardPoint(point.column, 14 - point.row)
        }
    }
}

public enum Board {
    public static let gridSize = 15
    public static let homeEntry = 51
    public static let finish = 56

    private static let quarter = (1...5).map { BoardPoint(6, Double($0)) }
        + (0...5).reversed().map { BoardPoint(Double($0), 6) }
        + [BoardPoint(0, 7), BoardPoint(0, 8)]

    public static let track = Seat.allCases.flatMap { seat in
        quarter.map { $0.rotated(for: seat) }
    }

    public static let safeSquares: Set<Int> = Set(Seat.allCases.flatMap {
        [$0.rawValue * 13, $0.rawValue * 13 + 8]
    })

    public static func trackIndex(for token: Token) -> Int? {
        guard case let .moving(progress) = token.position,
              (0..<homeEntry).contains(progress) else { return nil }
        return (token.seat.rawValue * 13 + progress) % track.count
    }

    public static func lane(for seat: Seat) -> [BoardPoint] {
        (1...6).map { BoardPoint(7, Double($0)).rotated(for: seat) }
    }

    public static func yard(for seat: Seat) -> [BoardPoint] {
        (0..<4).map { slot in
            BoardPoint(1.5 + Double(slot / 2) * 2,
                       1.5 + Double(slot % 2) * 2).rotated(for: seat)
        }
    }

    public static func point(for token: Token) -> BoardPoint {
        switch token.position {
        case .yard:
            return yard(for: token.seat)[token.slot]
        case let .moving(progress):
            if let index = trackIndex(for: token) { return track[index] }
            return lane(for: token.seat)[progress - homeEntry]
        case .home:
            return lane(for: token.seat)[5]
        }
    }

    public static func movementPath(from start: Token, to end: Token) -> [BoardPoint] {
        guard start.id == end.id, start.position != end.position else { return [] }
        guard case let .moving(current) = start.position else { return [point(for: end)] }
        let destination: Int
        switch end.position {
        case .yard: return [point(for: end)]
        case let .moving(progress): destination = progress
        case .home: destination = finish
        }
        guard destination > current else { return [] }
        return ((current + 1)...destination).map { progress in
            var step = start
            step.position = progress == finish ? .home : .moving(progress)
            return point(for: step)
        }
    }
}

public struct BoardPreferences: Codable, Equatable, Sendable {
    public private(set) var vertical: Double
    public private(set) var padding: Double
    public static let defaults = BoardPreferences()
    public static let verticalRange = -1.0...1.0
    public static let paddingRange = 6.0...36.0

    public init(vertical: Double = 0, padding: Double = 12) {
        self.vertical = vertical.isFinite ? min(1, max(-1, vertical)) : 0
        self.padding = padding.isFinite ? min(36, max(6, padding)) : 12
    }
}

public struct BoardLayout: Equatable, Sendable {
    public let side: Double
    public let offset: Double

    public init(width: Double, height: Double, panelHeight: Double, preferences: BoardPreferences) {
        let padding = min(preferences.padding, max(0, (width - 210) / 2))
        side = max(0, min(width - 2 * padding, height - panelHeight))
        let spareHeight = max(0, height - side - panelHeight)
        offset = preferences.vertical * spareHeight / 2
    }
}
