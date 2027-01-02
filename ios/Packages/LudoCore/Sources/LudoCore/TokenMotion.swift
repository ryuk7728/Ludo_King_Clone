import Foundation

/// Coordinates and size in board cells, shared by still and moving pieces.
public struct PinPose: Equatable, Sendable {
    public let x, y, size: Double

    private init(x: Double, y: Double, size: Double) {
        self.x = x
        self.y = y
        self.size = size
    }

    public static let ringDiameter = 0.745 * 1.45

    // Screen coordinates in cells. Favor the colored head where a lower pin
    // covers the foot of a pin one row up. Discs have a single center.
    public func touchScore(x tx: Double, y ty: Double, disc: Bool) -> Double {
        let dx = tx - x, dy = ty - y
        if disc { return dx * dx + dy * dy }
        let head = dy + 0.66, foot = dy + 0.04
        return dx * dx + min(head * head, foot * foot + 0.08)
    }

    public init(point: BoardPoint, turns: Int, index: Int = 0, count: Int = 1,
                selected: Bool = false, activeCount: Int = 0, activeIndex: Int = 0) {
        let rotated = (0..<turns).reduce(point) { p, _ in BoardPoint(p.column, 14 - p.row) }
        let x = rotated.column + 0.5, y = rotated.row + 0.5
        // Spread legal siblings independently of inactive badges. Keep the same
        // offsets for rendering, touch resolution and the first frame of a hop.
        if selected && activeCount > 1 {
            let step = activeCount == 2 ? 0.40 : (activeCount == 3 ? 0.32 : 0.30)
            let offset = (Double(activeIndex) - Double(activeCount - 1) / 2) * step
            self.init(x: x + offset, y: y - (count > 4 ? 0.20 : 0), size: 0.745)
            return
        }
        guard count > 1 else {
            self.init(x: x, y: y, size: 0.745)
            return
        }
        // Use screen coordinates so rotating the board keeps each line across its lane.
        let horizontal = abs(rotated.row - 7) >= abs(rotated.column - 7)
        let finished = abs(rotated.row - 7) + abs(rotated.column - 7) == 1
        let lines = finished ? 1 : (count + 3) / 4
        let width = (count + lines - 1) / lines
        let row = index / width
        let inRow = min(width, count - row * width)
        let factor = finished ? 1 / Double(count) : min(0.67, 1.44 / Double(width))
        let spacing = finished ? 0.98 / Double(count) : 0.55 * factor
        let along = (Double(index % width) - Double(inRow - 1) / 2) * spacing
        let across = (Double(row) - Double(lines - 1) / 2) * 0.95 / Double(lines)
        let zoom = selected ? 1.0 : factor
        self.init(x: x + (horizontal ? along : across), y: y + (horizontal ? across : along),
                  size: 0.745 * zoom)
    }

    public init(token: Token, game: Game) {
        let point = Board.point(for: token)
        let seats = game.playingSeats
        let group = game.tokens.filter { seats.contains($0.seat) && Board.point(for: $0) == point }
        let choices = game.legalMoves
        let legal = Set(choices.map(\.id))
        let active = group.filter { legal.contains($0.id) }
        self.init(point: point, turns: 3 - game.setup.firstSeat.rawValue,
                  index: group.firstIndex(of: token) ?? 0, count: max(1, group.count),
                  selected: legal.contains(token.id), activeCount: active.count,
                  activeIndex: active.firstIndex(of: token) ?? 0)
    }

    // Keep the smaller heads visible even when the playable pin grows behind them.
    public func depth(selected: Bool, hasSelection: Bool, index: Int) -> Double {
        // Allocate a full layer per row, including the local badge and slot offsets.
        let layer = hasSelection ? 100 + floor(y) + (selected ? 0 : 0.64) : floor(y) + 1
        return layer + Double(index) * 0.02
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
    private var reverseTime: Double {
        Double(retreat.count - 1) * 0.034 / preferences.tokenSpeed
    }

    public var duration: Double {
        if isCaptureReturn { return reverseTime + 0.530 / preferences.tokenSpeed }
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
            if elapsed >= reverseTime {
                let t = (elapsed - reverseTime) / (duration - reverseTime)
                return retreat[0].toward(end, fraction: (1 - cos(Double.pi * t)) / 2, lift: 0, scale: 1)
            }
            let remaining = Double(retreat.count - 1) * (1 - elapsed / reverseTime)
            let i = Int(remaining)
            let next = min(i + 1, retreat.count - 1)
            let fraction = remaining - Double(i)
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
