import LudoCore
import SwiftUI

struct MatchScreen: View {
    let game: Game
    let session: GameSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var showLayout = false
    @State private var editingLayout = false
    @State private var showMenu = false
    @State private var removing: Seat?
    private var botTurn: Bool { game.setup.computers.contains(game.turn) }
    private var botReady: Bool { botTurn && scenePhase == .active && !session.animating && !showLayout && !showMenu && removing == nil }

    var body: some View {
        VStack(spacing: 4) {
            GeometryReader { proxy in
                let available = BoardLayout(width: proxy.size.width, height: proxy.size.height,
                                            panelHeight: 0, preferences: session.preferences)
                // Scale the Android 62-point tray relative to its 430-point board.
                let trayRatio = 62.0 / 430
                let roomForStage = max(0, Double(proxy.size.height) - 14)
                let heightLimit = roomForStage * trayRatio / (1 + 2 * trayRatio)
                let rowHeight = min(62, available.side * trayRatio, heightLimit)
                let positions = (0..<4).map { Seat.allCases[(game.setup.firstSeat.rawValue + $0) % 4] }
                let layout = BoardLayout(width: proxy.size.width, height: proxy.size.height,
                                         panelHeight: 2 * rowHeight + 14,
                                         preferences: session.preferences)
                VStack(spacing: 7) {
                    playerRow(positions[1], positions[2], height: rowHeight)
                    PlayBoard(game: game, side: layout.side, motion: session.movingToken,
                              acceptingMoves: !session.animating && !botTurn) {
                        session.move($0, reduceMotion: reduceMotion)
                    }
                    playerRow(positions[0], positions[3], height: rowHeight)
                }
                .frame(width: layout.side)
                .position(x: proxy.size.width / 2, y: proxy.size.height / 2 + layout.offset)
            }
            HStack {
                Button {
                    session.click()
                    showMenu = true
                } label: {
                    Image("match-menu").resizable().scaledToFit().frame(width: 44, height: 44)
                }
                .accessibilityLabel("Game menu").accessibilityIdentifier("game-menu")
                turnControls
                Color.clear.frame(width: 44, height: 44).accessibilityHidden(true)
            }.padding(.horizontal, 12)
        }
        .padding(.top, 6)
        .padding(.bottom, 6)
        .background {
            GeometryReader { proxy in
                Image("match-background")
                    .resizable()
                    .scaledToFill()
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .clipped()

            }
            .ignoresSafeArea()
        }
        .task(id: botReady ? game : nil) {
            guard botReady else { return }
            do { try await Task.sleep(for: .milliseconds(650)) } catch { return }
            if let move = game.computerMove { session.move(move, reduceMotion: reduceMotion) }
            else { session.roll(reduceMotion: reduceMotion) }
        }
        .sheet(isPresented: $showMenu, onDismiss: {
            if editingLayout { editingLayout = false; showLayout = true }
        }) {
            VStack(spacing: 16) {
                Text(game.setup.rules == .classic ? game.setup.mode.title : game.setup.rules.rawValue).font(.headline)
                Button("Board layout") { showMenu = false; editingLayout = true }
                    .accessibilityIdentifier("board-layout")
                Button(session.soundEnabled ? "Mute game sounds" : "Enable game sounds") { session.toggleSound() }
                if game.canRemovePlayer {
                    Menu("Remove player") {
                        ForEach(game.playingSeats, id: \.self) { seat in
                            Button(game.setup.name(for: seat)) { removing = seat }
                        }
                    }
                }
                Button("Save and leave") { showMenu = false; session.home() }
                Button("Resume") { showMenu = false }
            }
            .frame(maxWidth: .infinity).presentationDetents([.medium])
            .confirmationDialog("Remove this player from the match?", isPresented: Binding(
                get: { removing != nil }, set: { if !$0 { removing = nil } }
            ), presenting: removing) { seat in
                Button("Remove " + game.setup.name(for: seat), role: .destructive) {
                    session.removePlayer(seat)
                    removing = nil
                }
            }
        }
        .sheet(isPresented: $showLayout) {
            LayoutSheet(session: session)
        }
    }

    private func playerRow(_ left: Seat, _ right: Seat, height: Double) -> some View {
        HStack(spacing: 0) {
            panel(left, isLeft: true, height: height)
            Spacer(minLength: 0)
            panel(right, isLeft: false, height: height)
        }.frame(height: height)
    }

    @ViewBuilder
    private func panel(_ seat: Seat, isLeft: Bool, height: CGFloat) -> some View {
        if game.playingSeats.contains(seat) {
            let active = game.turn == seat
            let width = height * 192 / 104
            let dieWidth = height * 74 / 62
            let dieHeight = height * 85 / 62
            let dieLift = height * 16.5 / 62
            HStack(spacing: 2) {
                if !isLeft { hint(active, left: false, height: height) }
                ZStack {
                    Image(isLeft ? "dice-pad-left" : "dice-pad-right").resizable().scaledToFit()
                    Image(seat.pinAsset).resizable().scaledToFit().frame(height: height * 0.67)
                        .offset(x: width * (isLeft ? -0.29 : 0.29)).accessibilityHidden(true)
                    if active {
                        Button {
                            session.roll(reduceMotion: reduceMotion)
                        } label: {
                            Color.clear.frame(width: max(44, height), height: max(44, height))
                                .overlay {
                                    Image(session.rollFrame.map { "die-roll-\($0)" } ?? "die-\(session.visibleRoll ?? game.lastRoll ?? 1)")
                                        .resizable().scaledToFit()
                                        .frame(width: dieWidth, height: dieHeight)
                                        // Match the Android canvas bottom inset. The top of the PNG is transparent.
                                        .offset(y: -dieLift)
                                        .allowsHitTesting(false)
                                }
                                .contentShape(Rectangle())
                        }.buttonStyle(BoardArtworkButtonStyle())
                        .disabled(game.phase != .roll || session.animating || botTurn)
                        .offset(x: width * (isLeft ? 0.18 : -0.18))
                        .accessibilityLabel("Roll dice")
                        .accessibilityValue(game.setup.name(for: seat))
                        .accessibilityIdentifier("roll-die")
                    }
                }.frame(width: width, height: height)
                if isLeft { hint(active, left: true, height: height) }
            }
            .padding(isLeft ? .leading : .trailing, height * 15 / 62)
        }
    }

    private func hint(_ active: Bool, left: Bool, height: CGFloat) -> some View {
        Image(left ? "arrow_dice_hint_right" : "arrow_dice_hint")
            .resizable().scaledToFit().frame(width: height * 42 / 62)
            .opacity(active && game.phase == .roll && !session.animating ? 1 : 0)
            .accessibilityHidden(true)
    }

    private var turnControls: some View {
        VStack(spacing: 5) {
            if case let .choose(roll) = game.phase {
                Text("\(game.setup.name(for: game.turn)) rolled \(roll). Choose a token.")
                    .accessibilityIdentifier("choose-token")
            } else {
                Text(session.notice ?? "Roll the dice to play.")
                    .accessibilityIdentifier("turn-notice")
            }
        }
        .font(.subheadline.weight(.medium))
        .foregroundStyle(LudoTheme.muted)
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity, minHeight: 44)
        .padding(.horizontal, 12)
        .shadow(color: .black, radius: 2)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.18), value: game.phase)
    }
}

struct LayoutSheet: View {
    let session: GameSession
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Board layout").font(.headline).accessibilityAddTraits(.isHeader)
                Spacer()
                Button("Done") { dismiss() }
                    .accessibilityIdentifier("close-board-layout")
            }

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

            Button("Reset to default") {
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
        .presentationDetents([.height(252), .medium])
        .presentationDragIndicator(.visible)
    }
}
