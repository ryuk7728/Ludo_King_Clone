import Foundation

/// Coordinates and size in board cells, shared by still and moving pieces.
public struct PinPose: Equatable, Sendable {
    public let x, y, size: Double

    private init(x: Double, y: Double, size: Double) {
        self.x = x
        self.y = y
        self.size = size
    }

    public init(point: BoardPoint, turns: Int, index: Int = 0, count: Int = 1) {
        let columns = Int(ceil(sqrt(Double(count))))
        let rows = (count + columns - 1) / columns
        let spacing = 0.745 / Double(columns)
        let rotated = (0..<turns).reduce(point) { p, _ in BoardPoint(p.column, 14 - p.row) }
        self.init(x: rotated.column + 0.5 + (Double(index % columns) - Double(columns - 1) / 2) * spacing,
                  y: rotated.row + 0.5 + (Double(index / columns) - Double(rows - 1) / 2) * spacing,
                  size: spacing)
    }

    public init(token: Token, game: Game) {
        let point = Board.point(for: token)
        let active = game.playingSeats
        let group = game.tokens.filter { active.contains($0.seat) && Board.point(for: $0) == point }
        self.init(point: point, turns: 3 - game.setup.firstSeat.rawValue,
                  index: group.firstIndex(of: token) ?? 0, count: max(1, group.count))
    }

    fileprivate func toward(_ end: Self, fraction: Double, scale: Double) -> Self {
        Self(x: x + (end.x - x) * fraction, y: y + (end.y - y) * fraction,
             size: (size + (end.size - size) * fraction) * scale)
    }
}

public struct TokenStep: Equatable, Sendable {
    public let start, end: PinPose
    public let entering: Bool
    private let preferences: MotionPreferences
    public var duration: Double { entering ? preferences.yardDuration : preferences.stepDuration }

    public init(start: PinPose, end: PinPose, entering: Bool,
                preferences: MotionPreferences = MotionPreferences()) {
        self.preferences = preferences
        self.start = start
        self.end = end
        self.entering = entering
    }

    public func pose(elapsed: Double) -> PinPose {
        guard elapsed > 0 else { return start }
        guard elapsed < duration else { return end }
        let angle = Double.pi * elapsed / duration
        return start.toward(end, fraction: (1 - cos(angle)) / 2,
                            scale: entering || preferences.slide ? 1 : 1 + 0.4 * sin(angle))
    }
}
