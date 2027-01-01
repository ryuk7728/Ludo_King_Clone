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
        // Center incomplete rows too, e.g. the third piece in a 2+1 stack.
        let row = index / columns
        let inRow = min(columns, count - row * columns)
        let rotated = (0..<turns).reduce(point) { p, _ in BoardPoint(p.column, 14 - p.row) }
        // Only the four finish squares use a single line across the lane.
        if count > 1 && abs(rotated.row - 7) + abs(rotated.column - 7) == 1 {
            let offset = (Double(index) - Double(count - 1) / 2) * 0.98 / Double(count)
            self.init(x: rotated.column + 0.5 + (rotated.column == 7 ? offset : 0),
                      y: rotated.row + 0.5 + (rotated.row == 7 ? offset : 0),
                      size: 0.745 / Double(count))
            return
        }
        self.init(x: rotated.column + 0.5 + (Double(index % columns) - Double(inRow - 1) / 2) * spacing,
                  y: rotated.row + 0.5 + (Double(row) - Double(rows - 1) / 2) * spacing,
                  size: spacing)
    }

    public init(token: Token, game: Game) {
        let point = Board.point(for: token)
        // A selectable pin comes forward at the center of its square.
        // Use this same pose for the first frame after the tap.
        if game.legalMoves.contains(token) {
            self.init(point: point, turns: 3 - game.setup.firstSeat.rawValue)
            return
        }
        let active = game.playingSeats
        let group = game.tokens.filter { active.contains($0.seat) && Board.point(for: $0) == point }
        self.init(point: point, turns: 3 - game.setup.firstSeat.rawValue,
                  index: group.firstIndex(of: token) ?? 0, count: max(1, group.count))
    }

    fileprivate func toward(_ end: Self, fraction: Double, lift: Double, scale: Double) -> Self {
        Self(x: x + (end.x - x) * fraction, y: y + (end.y - y) * fraction - lift,
             size: (size + (end.size - size) * fraction) * scale)
    }
}

public struct TokenStep: Equatable, Sendable {
    public let start, end: PinPose
    public let entering: Bool
    private let preferences: MotionPreferences
    private let retreat: [PinPose]
    public var isCaptureReturn: Bool { !retreat.isEmpty }
    public var duration: Double {
        if isCaptureReturn { return 1 / preferences.tokenSpeed }
        return entering ? preferences.yardDuration : preferences.stepDuration
    }

    public init?(returning token: Token, in game: Game, preferences: MotionPreferences) {
        guard case let .moving(progress) = token.position, Board.trackIndex(for: token) != nil else { return nil }
        let turns = 3 - game.setup.firstSeat.rawValue
        let path = (0...progress).map { index -> PinPose in
            let point = Board.track[(token.seat.rawValue * 13 + index) % Board.track.count]
            return PinPose(point: point, turns: turns)
        }
        self.preferences = preferences
        retreat = path
        start = PinPose(token: token, game: game)
        end = PinPose(point: Board.yard(for: token.seat)[token.slot], turns: turns)
        entering = false
    }

    public init(start: PinPose, end: PinPose, entering: Bool,
                preferences: MotionPreferences = MotionPreferences()) {
        self.preferences = preferences
        retreat = []
        self.start = start
        self.end = end
        self.entering = entering
    }

    public func pose(elapsed: Double) -> PinPose {
        guard elapsed > 0 else { return start }
        guard elapsed < duration else { return end }
        if isCaptureReturn {
            let t = elapsed / duration
            if t >= 0.78 {
                let fraction = (1 - cos(Double.pi * (t - 0.78) / 0.22)) / 2
                return retreat[0].toward(end, fraction: fraction, lift: 0, scale: 1)
            }
            let remaining = Double(retreat.count - 1) * (1 - t / 0.78)
            let i = Int(remaining)
            let next = min(i + 1, retreat.count - 1)
            let fraction = (1 - cos(Double.pi * (remaining - Double(i)))) / 2
            return retreat[i].toward(next == retreat.count - 1 ? start : retreat[next],
                                     fraction: fraction, lift: 0, scale: 1)
        }
        let angle = Double.pi * elapsed / duration
        // Yard exits and slides stay grounded.
        let hop = entering || preferences.slide ? 0 : sin(angle)
        return start.toward(end, fraction: (1 - cos(angle)) / 2,
                            lift: 0.08 * hop, scale: 1 + 0.44 * hop)
    }
}
