import LudoCore
import SwiftUI

struct PlayBoard: View {
    let game: Game
    let side: Double
    let motion: GameSession.MovingToken?
    let preferences: MotionPreferences
    let acceptingMoves: Bool
    let onMove: (Token.ID) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var ringEpoch = Date()
    @State private var ringOffset = 0.0

    var body: some View {
        let cell = side / Double(Board.gridSize)
        let legal = Set(game.legalMoves.map(\.id))
        let tokens = game.tokens.filter { game.playingSeats.contains($0.seat) }
        // Once a piece leaves a stack, its former neighbors can occupy the vacated space.
        let groups = Dictionary(grouping: tokens.filter { $0.id != motion?.id }, by: Board.point(for:))
        let turns = (3 - game.setup.firstSeat.rawValue)
        ZStack {
            BoardArtwork()
                .rotationEffect(.degrees(Double(turns) * 90))
                .accessibilityHidden(true)
            if !reduceMotion {
                LandingLights(motion: motion, tokens: tokens, cell: cell)
                    .allowsHitTesting(false).accessibilityHidden(true)
            }
            ForEach(tokens) { token in
                let movement = motion?.id == token.id ? motion : nil
                let point = Board.point(for: token)
                let cluster = groups[point] ?? [token]
                let still = PinPose(point: point, turns: turns,
                                    index: cluster.firstIndex(of: token) ?? 0, count: cluster.count)
                let selectable = acceptingMoves && legal.contains(token.id)
                TimelineView(.animation(paused: movement == nil)) { _ in
                    pin(token, pose: movement?.pose ?? still, cell: cell, selectable: selectable)
                }
                .frame(width: side, height: side)
                .zIndex(movement != nil ? 2 : selectable ? 1 : 0)
                .animation(token.position == .yard && !reduceMotion ? .easeInOut(duration: preferences.yardDuration) : nil,
                           value: token.position)
            }
            ForEach(game.playingSeats, id: \.self) { seat in
                let quadrant = (seat.rawValue + turns) % 4
                let angle: Double = [90, 180, -90, 0][quadrant]
                let labelX: Double = [0.47, 12, 14.53, 3][quadrant]
                let labelY: Double = [3, 0.47, 12, 14.53][quadrant]
                Text(game.setup.name(for: seat))
                    .font(.game(cell * 0.665))
                    .foregroundStyle(.white).shadow(color: .black, radius: 1, y: 1)
                    .lineLimit(1).minimumScaleFactor(0.65).frame(width: cell * 5.5)
                    .rotationEffect(.degrees(angle))
                    .position(x: labelX * cell, y: labelY * cell)
                    .allowsHitTesting(false)
            }
        }
        .frame(width: side, height: side)
        .onChange(of: preferences.ringPeriod) { oldPeriod, _ in
            let now = Date()
            ringOffset = (ringOffset - 360 * now.timeIntervalSince(ringEpoch) / oldPeriod)
                .truncatingRemainder(dividingBy: 360)
            ringEpoch = now
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Ludo board")
        .accessibilityIdentifier("ludo-board")
    }

    private func pin(_ token: Token, pose: PinPose, cell: Double, selectable: Bool) -> some View {
        let distance = pose.size * cell
        let pinHeight = distance * 2
        // In the 41-unit pin layout, the center of the base is 16 units below the image center.
        let baseOffset = game.setup.stylish ? 0 : pinHeight * 16 / 41
        return Button {
            onMove(token.id)
        } label: {
            Image(game.setup.stylish ? token.seat.pinAsset + "-disc" : token.seat.pinAsset)
                .resizable()
                .scaledToFit()
                .frame(width: game.setup.stylish ? distance * 1.15 : pinHeight * 80 / 106,
                       height: game.setup.stylish ? distance * 1.15 : pinHeight)
                .background {
                    if !game.setup.stylish {
                        Circle().fill(
                            RadialGradient(colors: [.black.opacity(0.33), .black.opacity(0.25), .clear], center: .center,
                                           startRadius: 0, endRadius: distance * 0.64)
                        )
                        .frame(width: distance * 1.28)
                        .offset(y: baseOffset)
                    }
                }
                .background {
                    if selectable {
                        SelectionRing(preferences: preferences, epoch: ringEpoch, offset: ringOffset)
                            .frame(width: distance * 1.36, height: distance * 1.36)
                            .offset(y: baseOffset)
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(BoardArtworkButtonStyle())
        .position(x: pose.x * cell, y: pose.y * cell - baseOffset)
        .disabled(!selectable)
        .accessibilityLabel("\(game.setup.name(for: token.seat)), token \(token.slot + 1)")
        .accessibilityValue(positionLabel(token))
        .accessibilityIdentifier("board-token-\(token.id)")
    }

    private func positionLabel(_ token: Token) -> String {
        switch token.position {
        case .yard: "In yard"
        case .home: "Home"
        case let .moving(progress):
            progress == 0 ? "On start square" : "On the board"
        }
    }
}

// Keep inactive pieces and the locked die visible at full strength.
struct BoardArtworkButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
    }
}

struct BoardArtwork: View {
    var body: some View {
        Image("match-board")
            .resizable()
            .interpolation(.high)
            .aspectRatio(1, contentMode: .fit)
            .rotationEffect(.degrees(90))
    }
}

private struct SelectionRing: View {
    let preferences: MotionPreferences
    let epoch: Date
    let offset: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { tick in
            let elapsed = tick.date.timeIntervalSince(epoch)
            let phase = reduceMotion ? 0 : offset + preferences.selectionAngle(elapsed: elapsed)
            Canvas { context, size in
                let side = min(size.width, size.height)
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                var ring = Path()
                for index in 0..<9 {
                    let angle = phase + Double(index * 40)
                    var dash = Path()
                    dash.addArc(center: center, radius: side * 0.435, startAngle: .degrees(angle),
                                endAngle: .degrees(angle + 17), clockwise: false)
                    ring.addPath(dash)
                }
                context.stroke(ring, with: .color(.black.opacity(0.45)),
                               style: StrokeStyle(lineWidth: side * 0.12, lineCap: .round))
                context.stroke(ring, with: .color(.white),
                               style: StrokeStyle(lineWidth: side * 0.075, lineCap: .round))
            }
        }.allowsHitTesting(false)
    }
}

private struct LandingLights: View {
    let motion: GameSession.MovingToken?
    let tokens: [Token]
    let cell: Double

    private struct Light: Identifiable {
        let id: ContinuousClock.Instant
        let point: PinPose
        let color: Color
        let duration: Double
    }
    @State private var lights: [Light] = []

    var body: some View {
        ZStack {
            ForEach(lights) { light in
                Circle()
                    .fill(RadialGradient(colors: [light.color, .clear], center: .center,
                                         startRadius: 0, endRadius: cell * 0.65))
                    .frame(width: cell * 1.3, height: cell * 1.3)
                    .transition(.asymmetric(insertion: .identity, removal: .opacity.combined(with: .scale(scale: 2))))
                    .scaleEffect(0.5)
                    .position(x: (floor(light.point.x) + 0.5) * cell, y: (floor(light.point.y) + 0.5) * cell)
                    .task {
                        // Remove on the next update so successive lights can fade independently.
                        await Task.yield()
                        withAnimation(.easeOut(duration: light.duration)) {
                            lights.removeAll { $0.id == light.id }
                        }
                    }
            }
        }
        .frame(width: cell * 15, height: cell * 15)
        .onChange(of: motion) { previous, _ in
            guard let previous, !previous.step.entering,
                  let token = tokens.first(where: { $0.id == previous.id }) else { return }
            let colors: [Color] = [.red, .green, .yellow, .blue]
            lights.append(Light(id: previous.started, point: previous.step.end,
                                color: colors[token.seat.rawValue], duration: previous.step.duration * 5 / 3))
        }
    }
}
