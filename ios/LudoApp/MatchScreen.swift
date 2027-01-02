import LudoCore
import SwiftUI

private struct RollHint: ViewModifier {
    let sign, width, unit: CGFloat
    let reduced: Bool
    func body(content: Content) -> some View {
        TimelineView(.animation(paused: reduced)) { tick in
            let phase = tick.date.timeIntervalSinceReferenceDate * 4 * Double.pi
            let travel = reduced ? 0.0 : 7 * cos(phase)
            content.offset(x: sign * (width / 2 + (26 + travel) * unit))
        }
    }
}

struct MatchScreen: View {
    enum Overlay { case menu, players, layout }
    let game: Game
    let session: GameSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var panel: Overlay?
    @State private var removing: Seat?
    @State private var intro = true

    private var bot: Bool { game.setup.computers.contains(game.turn) }
    private var ready: Bool { panel == nil && !session.animating && !intro && scenePhase == .active }

    var body: some View {
        ZStack {
            GameBackdrop(asset: "match-background")
            GeometryReader { proxy in
                let stage = MatchStage(width: proxy.size.width, height: proxy.size.height,
                                       preferences: session.preferences)
                let seats = (0..<4).map { Seat.allCases[(game.setup.firstSeat.rawValue + $0) % 4] }
                VStack(spacing: stage.gap) {
                    trays(seats[1], seats[2], stage)
                    PlayBoard(game: game, side: stage.side, motion: session.movingToken,
                              preferences: session.motionPreferences, acceptingMoves: ready && !bot) {
                        session.move($0, reduceMotion: reduceMotion)
                    }
                    trays(seats[0], seats[3], stage)
                }
                .frame(width: stage.side)
                .position(x: proxy.size.width / 2, y: stage.centerY)
                .overlay {
                    if intro {
                        Image("gamestarticon").resizable().scaledToFit()
                            .frame(width: stage.side * 0.65).allowsHitTesting(false)
                    }
                }
                .overlay(alignment: .bottomLeading) {
                    ArtworkButton("match-menu", "Game menu", "game-menu", 40) { panel = .menu }
                        .disabled(session.showingRank)
                        .padding(.leading, 15).padding(.bottom, 14)
                }
            }.accessibilityHidden(panel != nil)
            if let panel { popup(panel) }
        }
        .task {
            if !reduceMotion { try? await Task.sleep(for: .milliseconds(450)) }
            intro = false
        }
        .task(id: bot && ready ? game : nil) {
            guard bot && ready else { return }
            if game.computerMove == nil {
                do { try await Task.sleep(for: .milliseconds(400)) } catch { return }
            }
            if let id = game.computerMove { session.move(id, reduceMotion: reduceMotion) }
            else { session.roll(reduceMotion: reduceMotion) }
        }
    }

    private func trays(_ left: Seat, _ right: Seat, _ stage: MatchStage) -> some View {
        HStack(spacing: 0) {
            tray(left, left: true, stage)
            Spacer(minLength: 0)
            tray(right, left: false, stage)
        }
        .padding(.horizontal, stage.inset)
        .frame(width: stage.side, height: stage.trayHeight)
    }

    @ViewBuilder
    private func tray(_ seat: Seat, left: Bool, _ stage: MatchStage) -> some View {
        if game.playingSeats.contains(seat) {
            let active = seat == game.turn && !intro
            let sign: CGFloat = left ? 1 : -1
            let unit = stage.trayHeight / 62
            let width = stage.trayWidth
            let top = (seat.rawValue + 3 - game.setup.firstSeat.rawValue) % 4 < 2
            let extra = stage.extraReach(session.diceReach, top: top)
            let player = game.setup.name(for: seat)
            ZStack {
                Image(left ? "dice-pad-left" : "dice-pad-right").resizable()
                    .frame(width: width, height: stage.trayHeight)
                Image(seat.pinAsset).resizable().scaledToFit().frame(height: 40 * unit)
                    .offset(x: -sign * 32.5 * unit)
                if active {
                    Image(session.rollFrame.map { "die-roll-\($0)" } ?? "die-\(session.visibleRoll ?? game.lastRoll ?? 1)")
                        .resizable().scaledToFit().frame(width: 74 * unit, height: 85 * unit)
                        .offset(x: sign * 20.5 * unit, y: -16.5 * unit)
                    if game.phase == .roll && !session.animating && !bot {
                        Image(left ? "arrow_dice_hint_right" : "arrow_dice_hint")
                            .resizable().scaledToFit().frame(width: 42 * unit)
                            .modifier(RollHint(sign: sign, width: width, unit: unit, reduced: reduceMotion))
                    }
                }
            }
            .frame(width: width, height: stage.trayHeight)
            .accessibilityHidden(true)
            .overlay {
                if active {
                    Button { session.roll(reduceMotion: reduceMotion) } label: {
                        Color.clear.frame(width: stage.targetWidth, height: stage.targetHeight + extra)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(BoardArtworkButtonStyle())
                    .offset(y: (top ? -1.0 : 1.0) * extra / 2)
                    .disabled(!ready || bot || game.phase != .roll)
                    .accessibilityIdentifier("roll-die")
                    .accessibilityLabel("Roll dice")
                    .accessibilityValue(player)
                }
            }
        }
    }

    @ViewBuilder private func popup(_ page: Overlay) -> some View {
        if page == .layout {
            VStack {
                Spacer()
                LayoutSheet(session: session) { panel = nil }
                    .frame(maxHeight: 566).background { Image("settingsbg").resizable() }
            }
        } else {
            GamePanel(back: { panel = page == .menu ? nil : .menu }) {
                switch page {
                case .menu:
                    Text("Menu").font(.game(30)).foregroundStyle(.yellow)
                    Button("Board & motion") { panel = .layout }.accessibilityIdentifier("board-layout")
                    Button(session.soundEnabled ? "Mute sound" : "Enable sound") { session.toggleSound() }
                    if game.canRemovePlayer { Button("Remove players") { panel = .players } }
                    Button("Save & Exit") { session.saveAndExit() }
                        .frame(minHeight: 44)
                        .foregroundStyle(LudoTheme.accent)
                        .accessibilityIdentifier("save-game")
                    ArtworkButton("continuebtn", "Resume", "resume", 54) { panel = nil }
                case .players:
                    Image("removeplayerstxt").resizable().scaledToFit().frame(height: 25)
                    ForEach(game.playingSeats, id: \.self) { seat in
                        HStack {
                            Image(seat.pinAsset).resizable().scaledToFit().frame(height: 38)
                            Text(game.setup.name(for: seat))
                            Spacer()
                            ArtworkButton("removeplayerbtnicon", "Remove player", "remove-\(seat.rawValue)", 44) {
                                removing = seat
                            }
                        }
                    }
                case .layout: EmptyView()
                }
            }
            .font(.game(22)).buttonStyle(GamePress())
            .confirmationDialog("Remove player?", isPresented: Binding(
                get: { removing != nil }, set: { if !$0 { removing = nil } }
            ), presenting: removing) { seat in
                Button("Remove " + game.setup.name(for: seat), role: .destructive) {
                    session.removePlayer(seat)
                    panel = nil
                }
            }
        }
    }
}

struct LayoutSheet: View {
    let session: GameSession
    let dismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Board & motion").font(.headline).accessibilityAddTraits(.isHeader)
                Spacer()
                Button("Done") { dismiss() }
                    .accessibilityIdentifier("close-board-layout")
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Vertical position").font(.subheadline)
                        Slider(value: Binding(get: { session.preferences.vertical },
                                              set: { session.updateLayout(vertical: $0) }),
                               in: BoardPreferences.verticalRange, step: 0.02) {
                            Text("Vertical position")
                        } minimumValueLabel: {
                            Image(systemName: "arrow.up")
                        } maximumValueLabel: {
                            Image(systemName: "arrow.down")
                        }
                        .accessibilityIdentifier("vertical-position")
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Side padding").font(.subheadline)
                        Slider(value: Binding(get: { session.preferences.padding },
                                              set: { session.updateLayout(padding: $0) }),
                               in: BoardPreferences.paddingRange, step: 1) {
                            Text("Side padding")
                        } minimumValueLabel: {
                            Image(systemName: "minus")
                        } maximumValueLabel: {
                            Image(systemName: "arrow.left.and.right")
                        }
                        .accessibilityIdentifier("side-padding")
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Dice touch area · +\(Int(session.diceReach)) pt")
                            .font(.subheadline).accessibilityIdentifier("dice-reach-value")
                        Slider(value: Binding(get: { session.diceReach },
                                              set: { session.setDiceReach($0) }),
                               in: MatchStage.reachRange, step: 4) {
                            Text("Dice touch area")
                        }
                        .accessibilityIdentifier("dice-reach")
                        Text("Extends toward the player, away from the board.")
                            .font(.caption)
                    }
                    Divider()
                    Picker("Token movement", selection: Binding(
                        get: { session.motionPreferences.slide },
                        set: { session.updateMotion(slide: $0) }
                    )) {
                        Text("Hop").tag(false)
                        Text("Slide").tag(true)
                    }
                    .pickerStyle(.segmented)
                    speedControl("Token speed", id: "token-speed", value: session.motionPreferences.tokenSpeed) {
                        session.updateMotion(tokenSpeed: $0)
                    }
                    speedControl("Dashed ring speed", id: "ring-speed", value: session.motionPreferences.ringSpeed) {
                        session.updateMotion(ringSpeed: $0)
                    }
                }
                .padding(.horizontal, 4)
            }

            Button("Reset to default") {
                session.setDiceReach(MatchStage.defaultReach)
                session.updateMotion(tokenSpeed: 1, ringSpeed: 1, slide: false)
                session.updateLayout(vertical: BoardPreferences.defaults.vertical,
                                     padding: BoardPreferences.defaults.padding)
            }
            .font(.subheadline.weight(.semibold))
            .accessibilityIdentifier("reset-board-layout")
        }
        .padding(.horizontal, 24)
        .padding(.top, 16)
        .padding(.bottom, 12)
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private func speedControl(_ title: String, id: String, value: Double,
                              update: @escaping (Double) -> Void) -> some View {
        let label = String(format: "%.2f", value) + "×"
        return VStack(spacing: 2) {
            HStack {
                Text(title)
                Spacer()
                Text(label).monospacedDigit().accessibilityIdentifier(id + "-value")
            }
            .font(.subheadline)
            HStack(spacing: 4) {
                Button { update(value - MotionPreferences.increment) } label: {
                    Image(systemName: "minus.circle").frame(width: 44, height: 44)
                }
                .accessibilityLabel("Decrease " + title)
                .accessibilityIdentifier(id + "-minus")
                .disabled(value <= MotionPreferences.speeds.lowerBound)
                Slider(value: Binding(get: { value }, set: update),
                       in: MotionPreferences.speeds, step: MotionPreferences.increment)
                    .accessibilityLabel(title)
                    .accessibilityValue(label)
                    .accessibilityIdentifier(id)
                Button { update(value + MotionPreferences.increment) } label: {
                    Image(systemName: "plus.circle").frame(width: 44, height: 44)
                }
                .accessibilityLabel("Increase " + title)
                .accessibilityIdentifier(id + "-plus")
                .disabled(value >= MotionPreferences.speeds.upperBound)
            }
            .font(.title3)
            .buttonStyle(.plain)
        }
    }
}
