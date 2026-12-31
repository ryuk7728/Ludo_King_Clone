public struct MotionPreferences: Equatable, Sendable {
    public static let speeds = 0.5...2.0
    public static let increment = 0.01
    public let tokenSpeed: Double
    public let ringSpeed: Double
    public let slide: Bool

    public init(tokenSpeed: Double = 1, ringSpeed: Double = 1, slide: Bool = false) {
        self.tokenSpeed = Self.validSpeed(tokenSpeed)
        self.ringSpeed = Self.validSpeed(ringSpeed)
        self.slide = slide
    }

    private static func validSpeed(_ value: Double) -> Double {
        guard value.isFinite else { return 1 }
        return min(speeds.upperBound, max(speeds.lowerBound, (100 * value).rounded() / 100))
    }

    public var ringPeriod: Double { 0.9 / ringSpeed }
}
