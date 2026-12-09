import AVFoundation
import UIKit
import LudoCore
import SwiftUI

struct GameBackdrop: View {
    let asset: String

    var body: some View {
        GeometryReader { space in
            Image(asset).resizable().scaledToFill()
                .frame(width: space.size.width, height: space.size.height).clipped()
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

struct HomeScreen: View {
    let session: GameSession
    private enum Opponent: String, Identifiable {
        case local, computer
        var id: Self { self }
    }

    @State private var opponent: Opponent?

    var body: some View {
        VStack(spacing: 20) {
            HStack {
                Spacer()
                Button { session.toggleMusic() } label: {
                    Image(systemName: session.musicEnabled ? "music.note" : "speaker.slash")
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel(session.musicEnabled ? "Mute menu music" : "Enable menu music")
            }
            Spacer()
            Text("Table Ludo").font(.system(size: 43, weight: .heavy, design: .rounded))
                .foregroundStyle(.yellow).shadow(color: .black, radius: 2, y: 3)
            HStack(spacing: 16) {
                menuTile("passnplay", "Pass and play", "new-match", againstComputer: false)
                menuTile("computer", "Play computer", "computer-match", againstComputer: true)
            }
            if let game = session.game {
                Button(game.phase == .finished ? "View results" : "Resume match") {
                    session.click()
                    session.resume()
                }
                .buttonStyle(PrimaryButton())
                .accessibilityIdentifier("resume-match")
            }
            Spacer()
        }
        .padding(24)
        .background(GameBackdrop(asset: "homebg"))
        .sheet(item: $opponent) { SetupScreen(session: session, computer: $0 == .computer) }
    }

    private func menuTile(_ asset: String, _ label: String, _ id: String, againstComputer: Bool) -> some View {
        Button {
            session.click()
            opponent = againstComputer ? .computer : .local
        } label: {
            Image(asset).resizable().scaledToFit().frame(maxWidth: 158)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityIdentifier(id)
    }
}

struct SetupScreen: View {
    let session: GameSession
    let computer: Bool
    @Environment(\.dismiss) private var dismiss
    @State private var playerCount = 2
    @State private var mode: MatchMode = .classic
    @State private var rules: RuleSet = .classic
    @State private var color: Seat = .indigo
    @State private var stylish = false
    @State private var bots: Set<Int> = []
    @State private var names = ["", "", "", ""]
    @State private var confirmReplace = false

    private var count: Int { rules == .team ? 4 : playerCount }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text(computer ? "Computer" : "Pass and play").font(.title.bold())
                    Spacer()
                    Button("Close") { dismiss() }
                }
                Picker("Rules", selection: $rules) {
                    ForEach(computer ? [.classic, .quick] : RuleSet.allCases, id: \.self) {
                        Text($0.rawValue).tag($0)
                    }
                }.pickerStyle(.segmented)
                if rules != .team {
                    Picker("Number of players", selection: $playerCount) {
                        ForEach(computer ? [2, 4] : [2, 3, 4], id: \.self) { Text("\($0)").tag($0) }
                    }.pickerStyle(.segmented).accessibilityIdentifier("player-count")
                }
                if rules != .quick {
                    Picker("Starting mode", selection: $mode) {
                        ForEach(MatchMode.allCases, id: \.self) { Text($0.title).tag($0) }
                    }.pickerStyle(.segmented).accessibilityIdentifier("starting-mode")
                } else {
                    Text("Two tokens start out. Bring one home to finish.").font(.subheadline)
                }
                Picker("Token style", selection: $stylish) {
                    Text("Pins").tag(false)
                    Text("Discs").tag(true)
                }.pickerStyle(.segmented)
                Text("Choose your color").font(.headline)
                HStack {
                    ForEach(Seat.allCases, id: \.self) { seat in
                        Button { color = seat } label: {
                            Image(stylish ? seat.pinAsset + "-disc" : seat.pinAsset).resizable().scaledToFit().frame(width: 42, height: 46)
                                .background(color == seat ? Color.white.opacity(0.25) : .clear, in: Circle())
                        }.accessibilityLabel(seat.title).accessibilityAddTraits(color == seat ? .isSelected : [])
                    }
                }
                ForEach(0..<(computer ? 1 : count), id: \.self) { i in
                    HStack {
                        TextField("Player \(i + 1)", text: $names[i])
                            .textFieldStyle(.roundedBorder).accessibilityIdentifier("name-\(i)")
                        if i > 0 && !computer {
                            Button(bots.contains(i) ? "Bot" : "Human") {
                                if !bots.insert(i).inserted { bots.remove(i) }
                            }.accessibilityLabel("Player \(i + 1) \(bots.contains(i) ? "computer" : "human")")
                        }
                    }
                }
                Button {
                    session.click()
                    if let game = session.game, game.phase != .finished { confirmReplace = true }
                    else { start() }
                } label: {
                    Image("gamemainplaybtn").resizable().scaledToFit().frame(height: 60)
                        .frame(maxWidth: .infinity)
                }.accessibilityLabel("Start match").accessibilityIdentifier("start-match")
            }.padding(24)
        }
        .background(GameBackdrop(asset: "selectgamebg"))
        .confirmationDialog("Replace the saved match?", isPresented: $confirmReplace) {
            Button("Start new match", role: .destructive, action: start)
            Button("Keep saved match", role: .cancel) {}
        }
    }

    private func start() {
        var players = names
        for i in 1..<count where computer || bots.contains(i) {
            if players[i].isEmpty { players[i] = count == 2 ? "Computer" : "Computer \(i)" }
        }
        session.start(MatchSetup(playerCount: count, mode: mode, names: players, rules: rules,
                                 firstSeat: color, computer: computer, botPlayers: bots, stylish: stylish))
        dismiss()
    }
}

struct ResultsScreen: View {
    let game: Game
    let session: GameSession

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                Image("congratsscrolliconwinnerlist").resizable().scaledToFit().accessibilityHidden(true)
                Text("Match results").font(.title.bold()).accessibilityIdentifier("match-results")
                ForEach(Array(game.standings.enumerated()), id: \.element) { index, seat in
                    let place = game.setup.rules == .team ? (seat.rawValue % 2 == game.turn.rawValue % 2 ? 1 : 2) : index + 1
                    HStack {
                        if place <= 3 {
                            Image("listwinner\(place)crown").resizable().scaledToFit().frame(width: 38, height: 42)
                        } else { Text("4").frame(width: 38) }
                        Image(seat.pinAsset).resizable().scaledToFit().frame(width: 25, height: 36)
                        Text(game.setup.name(for: seat)).font(.headline)
                        Spacer()
                        if place == 1 { Text("Winner").foregroundStyle(.yellow) }
                    }.padding(8).background(.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 10))
                }
                Button { session.start(game.setup) } label: {
                    Image("replaybtn").resizable().scaledToFit().frame(height: 56)
                }.accessibilityLabel("Play again")
                Button("Home", action: session.home).buttonStyle(SecondaryButton())
            }.padding(24)
        }.background {
            GameBackdrop(asset: "homebg")
            if !reduceMotion {
                VictoryFireworks(playing: phase == .active)
                    .blendMode(.screen).ignoresSafeArea().accessibilityHidden(true)
            }
        }
    }
}

private struct VictoryFireworks: UIViewRepresentable {
    let playing: Bool

    final class PlayerView: UIView {
        override class var layerClass: AnyClass { AVPlayerLayer.self }
        let queue = AVQueuePlayer()
        var looper: AVPlayerLooper?
    }

    func makeUIView(context: Context) -> PlayerView {
        let view = PlayerView()
        if let url = Bundle.main.url(forResource: "Fireworks", withExtension: "mp4"),
           let layer = view.layer as? AVPlayerLayer {
            view.queue.isMuted = true
            view.looper = AVPlayerLooper(player: view.queue, templateItem: AVPlayerItem(url: url))
            layer.player = view.queue
            layer.videoGravity = .resizeAspectFill
        }
        return view
    }

    func updateUIView(_ view: PlayerView, context: Context) {
        if playing { view.queue.play() } else { view.queue.pause() }
    }

    static func dismantleUIView(_ view: PlayerView, coordinator: ()) {
        view.queue.pause()
        view.looper?.disableLooping()
    }
}
