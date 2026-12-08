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
        let groups = Dictionary(grouping: game.tokens, by: Board.point(for:))
        ZStack {
            BoardArtwork()
                .accessibilityHidden(true)
            ForEach(game.tokens) { token in
                let moving = motion?.id == token.id
                let point = (moving ? motion?.point : nil) ?? Board.point(for: token)
                let cluster = moving ? [token] : groups[point] ?? [token]
                let index = cluster.firstIndex(of: token) ?? 0
                let columns = Int(ceil(sqrt(Double(cluster.count))))
                let rows = (cluster.count + columns - 1) / columns
                let distance = cell * 0.77 / Double(columns)
                let x = (point.column + 0.5) * cell
                    + (Double(index % columns) - Double(columns - 1) / 2) * distance
                let y = (point.row + 0.5) * cell
                    + (Double(index / columns) - Double(rows - 1) / 2) * distance
                Button {
                    onMove(token.id)
                } label: {
                    Image(token.seat.pinAsset)
                        .resizable()
                        .scaledToFit()
                        .frame(width: distance * 1.55, height: distance * 2.1)
                        .shadow(color: legal.contains(token.id) ? .white : .clear, radius: 2)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .position(x: x, y: y - distance * 0.80)
                .disabled(!acceptingMoves || !legal.contains(token.id))
                .accessibilityLabel("\(game.setup.name(for: token.seat)), token \(token.slot + 1)")
                .accessibilityValue(positionLabel(token))
                .accessibilityIdentifier("board-token-\(token.id)")
                .zIndex(moving ? 2 : legal.contains(token.id) ? 1 : 0)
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

struct BoardArtwork: View {
    var body: some View {
        Image("match-board")
            .resizable()
            .interpolation(.high)
            .aspectRatio(1, contentMode: .fit)
            .rotationEffect(.degrees(90))
    }
}
