import LudoCore
import SwiftUI

struct PlayBoard: View {
    let game: Game
    let side: Double
    let motion: GameSession.MovingToken?
    let acceptingMoves: Bool
    let onMove: (Token.ID) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let cell = side / Double(Board.gridSize)
        let legal = Set(game.legalMoves.map(\.id))
        let tokens = game.tokens.filter { game.playingSeats.contains($0.seat) }
        let groups = Dictionary(grouping: tokens, by: Board.point(for:))
        let turns = (3 - game.setup.firstSeat.rawValue)
        ZStack {
            BoardArtwork()
                .rotationEffect(.degrees(Double(turns) * 90))
                .accessibilityHidden(true)
            if game.phase == .roll && acceptingMoves {
                let active = (game.turn.rawValue + turns) % 4
                TurnOutline()
                    .frame(width: 6 * cell, height: 6 * cell)
                    .position(x: (active == 0 || active == 3 ? 3 : 12) * cell,
                              y: (active < 2 ? 3 : 12) * cell)
            }
            ForEach(tokens) { token in
                let moving = motion?.id == token.id
                let point = (moving ? motion?.point : nil) ?? Board.point(for: token)
                let cluster = moving ? [token] : groups[point] ?? [token]
                let index = cluster.firstIndex(of: token) ?? 0
                let columns = Int(ceil(sqrt(Double(cluster.count))))
                let rows = (cluster.count + columns - 1) / columns
                let distance = cell * 0.745 / Double(columns)
                let displayPoint = (0..<turns).reduce(point) { p, _ in BoardPoint(p.column, 14 - p.row) }
                let x = (displayPoint.column + 0.5) * cell
                    + (Double(index % columns) - Double(columns - 1) / 2) * distance
                let y = (displayPoint.row + 0.5) * cell
                    + (Double(index / columns) - Double(rows - 1) / 2) * distance
                let pinHeight = distance * 2
                Button {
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
                                .offset(y: pinHeight * 0.4)
                            }
                        }
                        .background {
                            if legal.contains(token.id) {
                                SelectionRing()
                                    .frame(width: distance * 1.36, height: distance * 1.36)
                                    .offset(y: game.setup.stylish ? 0 : pinHeight * 0.4)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(BoardArtworkButtonStyle())
                .keyframeAnimator(initialValue: 1.0, trigger: moving && !reduceMotion ? point : nil) { view, scale in
                    view.scaleEffect(scale, anchor: .bottom)
                } keyframes: { _ in
                    LinearKeyframe(moving && !reduceMotion ? 1.4 : 1, duration: 0.1)
                    LinearKeyframe(1, duration: 0.09)
                }
                .position(x: x, y: game.setup.stylish ? y : y - pinHeight * 0.4)
                .disabled(!acceptingMoves || !legal.contains(token.id))
                .accessibilityLabel("\(game.setup.name(for: token.seat)), token \(token.slot + 1)")
                .accessibilityValue(positionLabel(token))
                .accessibilityIdentifier("board-token-\(token.id)")
                .zIndex(moving ? 2 : legal.contains(token.id) ? 1 : 0)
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
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Ludo board")
        .accessibilityIdentifier("ludo-board")
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.26), value: game.tokens)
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
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60, paused: reduceMotion)) { tick in
            let phase = tick.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 0.9)
            Image("outercircle").resizable().scaledToFit()
                .rotationEffect(.degrees(reduceMotion ? 0 : 400 * phase))
        }.allowsHitTesting(false)
    }
}

private struct TurnOutline: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion)) { tick in
            let phase = tick.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 0.5)
            let intensity = reduceMotion ? 1.0 : abs(phase * 4 - 1)
            Rectangle().strokeBorder(.black.opacity(intensity * 109 / 255), lineWidth: 2.8)
        }.allowsHitTesting(false).accessibilityHidden(true)
    }
}
