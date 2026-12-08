import LudoCore
import SwiftUI

struct MatchScreen: View {
    let game: Game
    let session: GameSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showLayout = false
    @ScaledMetric(relativeTo: .caption) private var labelScale = 12.0

    var body: some View {
        VStack(spacing: 4) {
            header
            GeometryReader { proxy in
                let rowHeight = min(90, 54 + max(0, labelScale - 12))
                let layout = BoardLayout(width: proxy.size.width, height: proxy.size.height,
                                         panelHeight: 2 * rowHeight + 14,
                                         preferences: session.preferences)
                VStack(spacing: 7) {
                    playerRow(.coral, .jade, height: rowHeight)
                    PlayBoard(game: game, side: layout.side, onMove: session.move)
                    playerRow(.indigo, .gold, height: rowHeight)
                }
                .frame(width: layout.side)
                .position(x: proxy.size.width / 2, y: proxy.size.height / 2 + layout.offset)
            }
            turnControls
        }
        .padding(.top, 6)
        .padding(.bottom, 6)
        .sheet(isPresented: $showLayout) {
            LayoutSheet(session: session)
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Button(action: session.home) {
                Image(systemName: "chevron.left")
                    .font(.headline)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("Home")
            .accessibilityIdentifier("leave-match")
            Spacer(minLength: 0)
            Text(game.setup.mode.title)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("match-mode")
            Spacer(minLength: 0)
            Button {
                showLayout = true
            } label: {
                Label("Layout", systemImage: "slider.horizontal.3")
                    .font(.subheadline.weight(.semibold))
                    .labelStyle(.iconOnly)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("Board layout")
            .accessibilityIdentifier("board-layout")
        }
        .padding(.horizontal, 12)
    }

    private func playerRow(_ left: Seat, _ right: Seat, height: Double) -> some View {
        HStack(spacing: 8) {
            playerPanel(left)
            playerPanel(right)
        }
        .frame(height: height)
    }

    @ViewBuilder
    private func playerPanel(_ seat: Seat) -> some View {
        if game.setup.seats.contains(seat) {
            let active = game.turn == seat
            HStack(spacing: 6) {
                Circle()
                    .fill(seat.tint)
                    .frame(width: 10, height: 10)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(game.setup.name(for: seat))
                        .font(.caption.weight(.bold))
                        .lineLimit(1)
                    if active {
                        Text("Your turn")
                            .font(.caption2)
                            .foregroundStyle(LudoTheme.accent)
                    } else if let rank = game.standings.firstIndex(of: seat) {
                        Text("Place \(rank + 1)")
                            .font(.caption2)
                            .foregroundStyle(LudoTheme.muted)
                    } else {
                        let home = game.tokens.filter { $0.seat == seat && $0.position == .home }.count
                        Text("\(home)/4 home")
                            .font(.caption2)
                            .foregroundStyle(LudoTheme.muted)
                    }
                }
                Spacer(minLength: 0)
                if active {
                    Button(action: session.roll) {
                        Image(systemName: "die.face.\(game.lastRoll ?? 1).fill")
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundStyle(LudoTheme.ink)
                            .frame(width: 44, height: 44)
                            .background(LudoTheme.accent, in: RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                    .disabled(game.phase != .roll)
                    .accessibilityLabel("Roll dice")
                    .accessibilityValue(game.lastRoll.map { "Last roll \($0)" } ?? "")
                    .accessibilityIdentifier("roll-die")
                }
            }
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(LudoTheme.panel, in: RoundedRectangle(cornerRadius: 13))
            .overlay(RoundedRectangle(cornerRadius: 13)
                .strokeBorder(active ? seat.tint : LudoTheme.line, lineWidth: active ? 1.5 : 1))
        } else {
            Color.clear.frame(maxWidth: .infinity)
                .accessibilityHidden(true)
        }
    }

    private var turnControls: some View {
        VStack(spacing: 5) {
            if case let .choose(roll) = game.phase {
                Text("\(game.setup.name(for: game.turn)) rolled \(roll). Choose a token.")
                    .accessibilityIdentifier("choose-token")
                HStack(spacing: 10) {
                    ForEach(game.legalMoves) { token in
                        Button {
                            session.move(token.id)
                        } label: {
                            Text("\(token.slot + 1)")
                                .font(.headline.monospacedDigit())
                                .foregroundStyle(LudoTheme.ink)
                                .frame(width: 44, height: 44)
                                .background(token.seat.tint, in: Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Move token \(token.slot + 1)")
                        .accessibilityIdentifier("move-\(token.id)")
                    }
                }
            } else {
                Text(session.notice ?? "Roll the dice to play.")
                    .accessibilityIdentifier("turn-notice")
            }
        }
        .font(.subheadline.weight(.medium))
        .foregroundStyle(LudoTheme.muted)
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity, minHeight: 76)
        .padding(.horizontal, 12)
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
