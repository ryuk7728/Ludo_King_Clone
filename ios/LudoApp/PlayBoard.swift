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
        let choices = game.legalMoves
        let legal = Set(choices.map(\.id))
        let tokens = game.tokens.filter { game.playingSeats.contains($0.seat) }
        // Once a piece leaves a stack, its former neighbors can occupy the vacated space.
        let groups = Dictionary(grouping: tokens.filter { $0.id != motion?.id }, by: Board.point(for:))
        let turns = (3 - game.setup.firstSeat.rawValue)
        ZStack {
            BoardArtwork()
                .rotationEffect(.degrees(Double(turns) * 90))
                .accessibilityHidden(true)
            if game.phase != .finished {
                let quadrant = (game.turn.rawValue + turns) % 4
                YardPulse(reduced: reduceMotion)
                    .frame(width: 6 * cell, height: 6 * cell)
                    .position(x: (quadrant == 0 || quadrant == 3 ? 3 : 12) * cell,
                              y: (quadrant < 2 ? 3 : 12) * cell)
                    .allowsHitTesting(false)
            }
            if !reduceMotion {
                LandingLights(motion: motion, tokens: tokens, cell: cell)
                    .allowsHitTesting(false).accessibilityHidden(true)
            }
            ForEach(tokens) { token in
                let cluster = groups[Board.point(for: token)] ?? [token]
                piece(token, cluster: cluster, legal: legal, turns: turns, cell: cell)
            }
            ForEach(game.playingSeats, id: \.self) { seat in
                let quadrant = (seat.rawValue + turns) % 4
                let angle: Double = [90, 180, -90, 0][quadrant]
                let labelX: Double = [0.47, 12, 14.53, 3][quadrant]
                let labelY: Double = [3, 0.47, 12, 14.53][quadrant]
                if let rank = game.standings.firstIndex(of: seat), game.setup.rules != .team,
                   game.phase != .finished || rank < game.standings.count - 1 {
                    ZStack {
                        Image("winnercrown").resizable().scaledToFit().frame(width: cell * 4.55)
                        Image("winner\(rank + 1)number").resizable().scaledToFit()
                            .frame(height: cell * 1.21).offset(y: cell * 0.785)
                    }
                    .position(x: (quadrant == 0 || quadrant == 3 ? 3 : 12) * cell,
                              y: (quadrant < 2 ? 3 : 12) * cell)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Place \(rank + 1), \(game.setup.name(for: seat))")
                    .accessibilityIdentifier("place-\(rank + 1)")
                    .allowsHitTesting(false)
                }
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
        .overlay {
            if !reduceMotion { HomeSparkles(tokens: tokens, turns: turns, cell: cell).allowsHitTesting(false) }
        }
        .overlay {
            // One surface resolves overlaps. The original buttons still provide
            // independent accessibility actions and keyboard activation.
            if acceptingMoves && !choices.isEmpty {
                Color.clear
                    .frame(width: side, height: side + 2 * cell)
                    .contentShape(Rectangle())
                    .onTapGesture { location in
                        let x = location.x / cell, y = location.y / cell - 1
                        var best = 0.8 * 0.8
                        var selected: Token.ID?
                        for choice in choices {
                            let pose = PinPose(token: choice, game: game)
                            let score = pose.touchScore(x: x, y: y, disc: game.setup.stylish)
                            if score < best {
                                best = score
                                selected = choice.id
                            }
                        }
                        if let selected { onMove(selected) }
                    }
                    .accessibilityHidden(true)
            }
        }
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

    private func piece(_ token: Token, cluster: [Token], legal: Set<Token.ID>,
                       turns: Int, cell: Double) -> some View {
        let movement = motion?.id == token.id ? motion : nil
        let index = cluster.firstIndex(of: token) ?? 0
        let playable = acceptingMoves ? cluster.filter { legal.contains($0.id) } : []
        let active = playable.count
        let selectable = acceptingMoves && legal.contains(token.id)
        let point = Board.point(for: token)
        let still = PinPose(point: point, turns: turns, index: index, count: cluster.count,
                            selected: selectable, activeCount: active,
                            activeIndex: playable.firstIndex(of: token) ?? 0)
        let diameter = PinPose.ringDiameter * cell
        let depth = still.depth(selected: selectable, hasSelection: active > 0, index: index)
        let reflow: Animation? = reduceMotion || movement != nil ? nil
            : .easeInOut(duration: 0.12 / preferences.tokenSpeed)
        return TimelineView(.animation(paused: movement == nil)) { _ in
            pin(token, pose: movement?.pose ?? still, cell: cell, selectable: selectable,
                ring: selectable, ringDiameter: diameter)
        }
        .frame(width: side, height: side)
        .animation(reflow, value: cluster.count)
        .zIndex(movement == nil ? depth : 120)
    }

    private func rimColor(_ seat: Seat) -> Color {
        switch seat {
        case .coral: Color(red: 128/255, green: 44/255, blue: 35/255).opacity(240/255)
        case .gold: Color(red: 111/255, green: 42/255, blue: 34/255).opacity(240/255)
        default: Color(red: 95/255, green: 31/255, blue: 50/255).opacity(228/255)
        }
    }

    private func pin(_ token: Token, pose: PinPose, cell: Double, selectable: Bool,
                     ring: Bool, ringDiameter: Double) -> some View {
        let distance = pose.size * cell
        let pinHeight = distance * (1.56 / 0.745)
        // Compress only the artwork, preserving the cell center as the pivot of both rings.
        let baseOffset = game.setup.stylish ? 0 : pinHeight * (0.95 * 16 / 41 - 0.058 / 1.56)
        return Button {
            onMove(token.id)
        } label: {
            Image(game.setup.stylish ? token.seat.pinAsset + "-disc" : token.seat.pinAsset)
                .resizable()
                .scaledToFit()
                .frame(width: game.setup.stylish ? distance * 1.15 : pinHeight * 80 / 106,
                       height: game.setup.stylish ? distance * 1.15 : pinHeight)
                .scaleEffect(x: 1, y: game.setup.stylish ? 1 : 0.95)
                .background {
                    if !game.setup.stylish {
                        let diameter = distance * 1.45
                        Circle().stroke(rimColor(token.seat),
                                        lineWidth: diameter * 0.09)
                        .background { Circle().stroke(.black.opacity(0.125), lineWidth: diameter * 0.116) }
                        .frame(width: diameter * 0.646, height: diameter * 0.646)
                        .offset(y: baseOffset)
                    }
                }
                .background {
                    if ring {
                        SelectionRing(preferences: preferences, epoch: ringEpoch, offset: ringOffset)
                            .frame(width: ringDiameter, height: ringDiameter)
                            .offset(y: baseOffset)
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(BoardArtworkButtonStyle())
        .position(x: pose.x * cell, y: pose.y * cell - baseOffset)
        .allowsHitTesting(selectable)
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
            .overlay {
                Canvas { context, size in
                    let cell = size.width / 15
                    let colors = [Color(red: 1/255, green: 161/255, blue: 71/255),
                                  Color(red: 1, green: 224/255, blue: 27/255),
                                  Color(red: 236/255, green: 29/255, blue: 39/255),
                                  Color(red: 41/255, green: 182/255, blue: 246/255)]
                    let origins = [CGPoint(x: 2, y: 2), CGPoint(x: 11, y: 2),
                                   CGPoint(x: 2, y: 11), CGPoint(x: 11, y: 11)]
                    let offsets: [CGFloat] = [0, 2]
                    let diameter: CGFloat = cell * 1.07
                    for (origin, color) in zip(origins, colors) {
                        for dx in offsets {
                            for dy in offsets {
                                let x = (origin.x + dx) * cell - diameter / 2
                                let y = (origin.y + dy) * cell - diameter / 2
                                let rect = CGRect(x: x, y: y, width: diameter, height: diameter)
                                context.fill(Path(ellipseIn: rect), with: .color(color))
                            }
                        }
                    }
                }.allowsHitTesting(false)
            }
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
                let radius = side * 0.44
                let band = CGRect(x: center.x - radius, y: center.y - radius,
                                  width: radius * 2, height: radius * 2)
                context.stroke(Path(ellipseIn: band),
                               with: .color(Color(red: 35/255, green: 20/255, blue: 26/255).opacity(0.72)),
                               lineWidth: side * 0.115)
                // Stroke the arcs separately. Combining the paths can join neighboring
                // endpoints and turn the seven dashes into one nearly continuous arc.
                for index in 0..<7 {
                    let angle = phase + Double(index) * (360.0 / 7)
                    var dash = Path()
                    dash.move(to: CGPoint(x: center.x + cos(angle * .pi / 180) * side * 0.44,
                                          y: center.y + sin(angle * .pi / 180) * side * 0.44))
                    dash.addArc(center: center, radius: side * 0.44, startAngle: .degrees(angle),
                                endAngle: .degrees(angle + 19), clockwise: false)
                    context.stroke(dash, with: .color(.black.opacity(0.42)),
                                   style: StrokeStyle(lineWidth: side * 0.134, lineCap: .round))
                    context.stroke(dash, with: .color(.white),
                                   style: StrokeStyle(lineWidth: side * 0.09, lineCap: .round))
                }
            }
        }.allowsHitTesting(false)
    }
}

private struct YardPulse: View {
    let reduced: Bool

    var body: some View {
        TimelineView(.animation(paused: reduced)) { tick in
            let phase = tick.date.timeIntervalSinceReferenceDate * (2 * Double.pi / 0.6)
            let shade = reduced ? 0.24 : 0.22 * (1 - cos(phase))
            GeometryReader { proxy in
                Rectangle().strokeBorder(.black.opacity(shade), lineWidth: proxy.size.width / 6)
            }
        }
    }
}

private struct HomeSparkles: View {
    let tokens: [Token]
    let turns: Int
    let cell: Double
    @State private var start: Date?
    @State private var center: CGPoint = .zero

    var body: some View {
        TimelineView(.animation(paused: start == nil)) { tick in
            Canvas { context, size in
                guard let start else { return }
                let t = tick.date.timeIntervalSince(start) / 0.95
                guard t >= 0 && t < 1 else { return }
                for i in 0..<28 {
                    let angle = Double(i) * 2.4
                    let color: Color = i % 4 == 0 ? Color(red: 1, green: 0.925, blue: 0.596) : .white
                    for j in 0..<8 {
                        let u = t - Double(j) * 0.011
                        if u <= 0 { continue }
                        let r = (1 - (1 - u) * (1 - u)) * size.width * (0.38 + Double(i % 5) * 0.065)
                        let x = center.x + r * cos(angle)
                        let y = center.y + r * sin(angle) + size.height * 0.19 * u * u
                        let d = size.width * (j == 0 ? 0.014 : 0.007)
                        let rect = CGRect(x: x - d / 2, y: y - d / 2, width: d, height: d)
                        context.opacity = (1 - t * t) * (1 - Double(j) / 8)
                        context.fill(Path(ellipseIn: rect), with: .color(color))
                    }
                }
            }
        }
        .onChange(of: tokens) { before, after in
            if let winner = after.first(where: { token in
                token.position == .home && before.contains { $0.id == token.id && $0.position != .home }
            }) {
                let point = PinPose(point: Board.point(for: winner), turns: turns)
                center = CGPoint(x: cell * point.x, y: cell * point.y)
                start = Date()
            }
        }
        .task(id: start) {
            guard start != nil else { return }
            do { try await Task.sleep(for: .milliseconds(960)) } catch { return }
            start = nil
        }
        .accessibilityHidden(true)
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
            guard let previous, !previous.step.entering, !previous.step.isCaptureReturn,
                  let token = tokens.first(where: { $0.id == previous.id }) else { return }
            let colors: [Color] = [.red, .green, .yellow, .blue]
            lights.append(Light(id: previous.started, point: previous.step.end,
                                color: colors[token.seat.rawValue], duration: previous.step.duration * 1.2))
        }
    }
}
