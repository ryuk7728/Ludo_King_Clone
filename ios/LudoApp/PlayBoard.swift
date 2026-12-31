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
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Ludo board")
        .accessibilityIdentifier("ludo-board")
    }

    private func pin(_ token: Token, pose: PinPose, cell: Double, selectable: Bool) -> some View {
        let distance = pose.size * cell
        let pinHeight = distance * 2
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
                        .offset(y: pinHeight * 0.4)
                    }
                }
                .background {
                    if selectable {
                        SelectionRing(preferences: preferences)
                            .frame(width: distance * 1.36, height: distance * 1.36)
                            .offset(y: game.setup.stylish ? 0 : pinHeight * 0.4)
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(BoardArtworkButtonStyle())
        .position(x: pose.x * cell, y: pose.y * cell - (game.setup.stylish ? 0 : pinHeight * 0.4))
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
    @State private var start = Date()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60, paused: reduceMotion)) { tick in
            let elapsed = tick.date.timeIntervalSince(start)
            Image("outercircle").resizable().scaledToFit()
                .rotationEffect(.degrees(reduceMotion ? 0 : preferences.selectionAngle(elapsed: elapsed)))
        }.allowsHitTesting(false)
    }
}
