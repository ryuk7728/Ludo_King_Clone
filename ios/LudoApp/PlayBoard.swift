import LudoCore
import SwiftUI

struct PlayBoard: View {
    let game: Game
    let side: Double
    let onMove: (Token.ID) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let cell = side / Double(Board.gridSize)
        let legal = Set(game.legalMoves.map(\.id))
        let groups = Dictionary(grouping: game.tokens, by: Board.point(for:))
        ZStack {
            BoardArtwork(active: Set(game.setup.seats))
                .accessibilityHidden(true)
            ForEach(game.tokens) { token in
                let point = Board.point(for: token)
                let cluster = groups[point] ?? [token]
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
                    disc(tint: token.seat.tint, selectable: legal.contains(token.id))
                        .frame(width: distance * 0.94, height: distance * 0.94)
                }
                .buttonStyle(.plain)
                .position(x: x, y: y)
                .disabled(!legal.contains(token.id))
                .accessibilityLabel("\(game.setup.name(for: token.seat)), token \(token.slot + 1)")
                .accessibilityValue(positionLabel(token))
                .accessibilityIdentifier("board-token-\(token.id)")
                .zIndex(legal.contains(token.id) ? 1 : 0)
            }
        }
        .frame(width: side, height: side)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(LudoTheme.line))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Ludo board")
        .accessibilityIdentifier("ludo-board")
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.26), value: game.tokens)
    }

    private func disc(tint: Color, selectable: Bool) -> some View {
        Circle()
            .fill(tint.gradient)
            .overlay(Circle().strokeBorder(selectable ? .white : LudoTheme.ink,
                                           lineWidth: selectable ? 2.5 : 1.25))
            .overlay(Circle().strokeBorder(.white.opacity(0.68), lineWidth: 1).padding(4))
            .shadow(color: .black.opacity(0.34), radius: 2, y: 1)
            .contentShape(Circle())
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
    let active: Set<Seat>

    var body: some View {
        Canvas { context, size in
            let cell = size.width / Double(Board.gridSize)
            let paper = Color(red: 0.94, green: 0.91, blue: 0.83)
            let grid = LudoTheme.ink.opacity(0.18)

            func rectangle(row: Double, column: Double, side: Double = 1) -> CGRect {
                CGRect(x: column * cell, y: row * cell, width: side * cell, height: side * cell)
            }

            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(paper))
            for seat in Seat.allCases {
                let yardTop: BoardPoint = switch seat {
                case .coral: BoardPoint(0, 0)
                case .jade: BoardPoint(0, 9)
                case .gold: BoardPoint(9, 9)
                case .indigo: BoardPoint(9, 0)
                }
                let tint = seat.tint.opacity(active.contains(seat) ? 1 : 0.30)
                let yard = Path(rectangle(row: yardTop.row, column: yardTop.column, side: 6))
                context.fill(yard, with: .color(tint))
                let inset = rectangle(row: yardTop.row + 0.64, column: yardTop.column + 0.64, side: 4.72)
                context.fill(Path(roundedRect: inset, cornerRadius: cell * 0.5), with: .color(LudoTheme.ink))
                for point in Board.yard(for: seat) {
                    let well = Path(ellipseIn: rectangle(row: point.row + 0.03,
                                                         column: point.column + 0.03, side: 0.94))
                    context.fill(well, with: .color(tint.opacity(0.23)))
                    context.stroke(well, with: .color(tint.opacity(0.66)), lineWidth: 1.2)
                }
                for point in Board.lane(for: seat).dropLast() {
                    let square = Path(rectangle(row: point.row, column: point.column))
                    context.fill(square, with: .color(tint))
                    context.stroke(square, with: .color(grid), lineWidth: 0.7)
                }
            }
            for (index, point) in Board.track.enumerated() {
                let square = rectangle(row: point.row, column: point.column)
                if index % 13 == 0 {
                    context.fill(Path(square), with: .color(Seat.allCases[index / 13].tint))
                }
                context.stroke(Path(square), with: .color(grid), lineWidth: 0.7)
                if Board.safeSquares.contains(index) {
                    let radius = cell * 0.23
                    let mark = Path { path in
                        path.move(to: CGPoint(x: square.midX, y: square.midY - radius))
                        path.addLine(to: CGPoint(x: square.midX + radius, y: square.midY))
                        path.addLine(to: CGPoint(x: square.midX, y: square.midY + radius))
                        path.addLine(to: CGPoint(x: square.midX - radius, y: square.midY))
                        path.closeSubpath()
                    }
                    context.stroke(mark, with: .color(LudoTheme.ink.opacity(0.59)), lineWidth: 1.2)
                }
            }
            drawCenter(context, cell: cell)
        }
    }

    private func drawCenter(_ context: GraphicsContext, cell: Double) {
        let corners = [CGPoint(x: 6 * cell, y: 6 * cell), CGPoint(x: 9 * cell, y: 6 * cell),
                       CGPoint(x: 9 * cell, y: 9 * cell), CGPoint(x: 6 * cell, y: 9 * cell)]
        let center = CGPoint(x: 7.5 * cell, y: 7.5 * cell)
        let clockwise: [Seat] = [.jade, .gold, .indigo, .coral]
        for index in corners.indices {
            let triangle = Path { path in
                path.move(to: center)
                path.addLine(to: corners[index])
                path.addLine(to: corners[(index + 1) % corners.count])
                path.closeSubpath()
            }
            context.fill(triangle, with: .color(clockwise[index].tint))
        }
        let ring = CGRect(x: center.x - cell * 0.27, y: center.y - cell * 0.27,
                          width: cell * 0.54, height: cell * 0.54)
        context.stroke(Path(ellipseIn: ring), with: .color(LudoTheme.ink), lineWidth: 1.4)
    }
}
