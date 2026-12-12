import AVFoundation
import LudoCore
import SwiftUI
import UIKit

struct HomeScreen: View {
    enum Page { case welcome, profile, lobby, settings, stats, local, computer }
    let session: GameSession
    @State private var page: Page
    @State private var unavailable = false

    init(session: GameSession) {
        self.session = session
        _page = State(initialValue: session.profileName.isEmpty ? .welcome : .lobby)
    }

    var body: some View {
        ZStack {
            GameBackdrop(asset: "homebg")
            if page == .welcome {
                VStack(spacing: 30) {
                    title
                    ArtworkButton("playguest", "Play as Guest", "guest", 56) { page = .profile }
                        .overlay { Image("playasguesttxt").resizable().scaledToFit().frame(height: 22).allowsHitTesting(false) }
                }
            } else {
                lobby.disabled(page != .lobby).accessibilityHidden(page != .lobby)
                switch page {
                case .profile:
                    ProfileEditor(session: session) {
                        page = session.profileName.isEmpty ? .welcome : .lobby
                    }
                case .local, .computer:
                    GameSetupScreen(session: session, computer: page == .computer) { page = .lobby }
                case .stats:
                    statistics
                case .settings:
                    settings
                default: EmptyView()
                }
            }
            if unavailable {
                Image("nointernet").resizable().scaledToFit().padding(22)
                    .accessibilityLabel("No internet connection")
                    .task {
                        try? await Task.sleep(for: .milliseconds(1500))
                        unavailable = false
                    }
            }
        }.font(.game(20))
    }

    private var title: some View {
        VStack(spacing: 3) {
            Image("match-board").resizable().scaledToFit().frame(width: 100, height: 100)
                .clipShape(RoundedRectangle(cornerRadius: 12)).rotationEffect(.degrees(-8))
            Text("TABLE LUDO").font(.game(42)).foregroundStyle(.yellow).shadow(color: .black, radius: 3, y: 3)
        }.accessibilityElement(children: .combine)
    }

    private var lobby: some View {
        GeometryReader { proxy in
            let width = min(proxy.size.width, proxy.size.height * 0.55)
            let tile = width * 0.32
            VStack(spacing: 0) {
                header.frame(height: width * 0.23518)
                ZStack(alignment: .topTrailing) {
                    title.frame(maxWidth: .infinity).padding(.top, 12)
                    VStack(spacing: 0) {
                        ArtworkButton("settings", "Settings", "settings", 54) { page = .settings }
                        ArtworkButton("friends", "Friends", "friends", 54) { unavailable = true }
                    }
                }
                Spacer(minLength: 4)
                Grid(horizontalSpacing: width * 0.06, verticalSpacing: 0) {
                    GridRow {
                        tileButton("playonline2", "Play online", "online", tile) { unavailable = true }
                        tileButton("playwithfriends", "Play with friends", "friends-match", tile) { unavailable = true }
                    }
                    GridRow {
                        tileButton("computer", "Computer", "computer-match", tile) { page = .computer }
                        tileButton("passnplay", "Pass and play", "new-match", tile) { page = .local }
                    }
                }
                if let game = session.game {
                    Button(game.phase == .finished ? "View results" : "Resume match") { session.resume() }
                        .frame(width: 178, height: 48).background { Image("npbtnbg").resizable() }
                        .accessibilityIdentifier("resume-match")
                } else {
                    ArtworkButton("tmnt", "Tournament", "tournament", 64) { unavailable = true }
                }
                Spacer(minLength: 4)
            }.frame(width: width, height: proxy.size.height).frame(maxWidth: .infinity)
        }
    }

    private func tileButton(_ image: String, _ label: String, _ id: String, _ width: CGFloat,
                            action: @escaping () -> Void) -> some View {
        Button { session.click(); action() } label: {
            Image(image).resizable().scaledToFit().frame(width: width, height: width * 1.14)
                .contentShape(Rectangle())
        }.buttonStyle(GamePress()).accessibilityLabel(label).accessibilityIdentifier(id)
    }

    private var header: some View {
        ZStack(alignment: .top) {
            Image("topheader").resizable()
            HStack {
                ArtworkButton("inventory", "Inventory", "inventory", 55) { unavailable = true }
                VStack(spacing: 2) {
                    HStack(spacing: 6) {
                        Image("coins").resizable().scaledToFit().frame(width: 29)
                        Text("1,000")
                        Spacer()
                        ArtworkButton("shop", "Shop", "shop", 35) { unavailable = true }
                        Spacer()
                        Text("100")
                        Image("diamond").resizable().scaledToFit().frame(width: 22)
                    }.font(.game(16)).frame(height: 32)
                        .background { Image("coinndiamondlayoutbg").resizable().frame(height: 22) }
                    Text(session.profileName).lineLimit(1).font(.game(17))
                }
                Button { page = .stats } label: {
                    Image(session.avatar).resizable().scaledToFill().frame(width: 54, height: 54)
                        .clipped().overlay { Image("avatarbg").resizable() }
                }.accessibilityLabel("Profile and statistics").accessibilityIdentifier("profile")
            }.padding(.horizontal, 7).padding(.top, 5)
        }
    }

    private var settings: some View {
        GamePanel(back: { page = .lobby }) {
            Image("settingstabheading").resizable().scaledToFit().frame(height: 38)
            Image("audioitembg").resizable().scaledToFit()
            HStack {
                Text("Sound")
                Spacer()
                ArtworkButton(session.soundEnabled ? "soundon" : "soundoff", "Sound", "toggle-sound", 58) {
                    session.toggleSound()
                }.accessibilityValue(session.soundEnabled ? "On" : "Off")
            }
            HStack {
                Text("Music")
                Spacer()
                ArtworkButton(session.musicEnabled ? "musicon" : "musicoff", "Music", "toggle-music", 58) {
                    session.toggleMusic()
                }.accessibilityValue(session.musicEnabled ? "On" : "Off")
            }
            ArtworkButton("statisticsbtn", "Statistics", "statistics", 40) { page = .stats }
            ArtworkButton("editprofilebtn", "Edit profile", "edit-profile", 54) { page = .profile }
        }
    }

    private var statistics: some View {
        GamePanel(back: { page = .lobby }) {
            Image("statisticsbtn").resizable().scaledToFit().frame(height: 45)
            Image(session.avatar).resizable().scaledToFit().frame(height: 76)
            Text(session.profileName)
            Text("Against computer").foregroundStyle(.yellow)
            HStack(spacing: 28) {
                Label("\(session.wins) wins", systemImage: "trophy.fill")
                Label("\(session.losses) losses", systemImage: "flag.fill")
            }.accessibilityIdentifier("record")
            ArtworkButton("editprofilebtn", "Edit profile", "edit-profile", 54) { page = .profile }
        }
    }
}

private struct ProfileEditor: View {
    let session: GameSession
    let close: () -> Void
    @State private var name = ""
    @State private var avatar = "dpdefault"

    var body: some View {
        GamePanel(back: close) {
            Image("selectpptxt").resizable().scaledToFit().frame(height: 24)
            HStack {
                Image(avatar).resizable().scaledToFit().frame(width: 60, height: 60)
                TextField("Guest name", text: $name)
                    .foregroundStyle(.black).padding(10).background { Image("usernamebg").resizable() }
                    .accessibilityIdentifier("guest-name").submitLabel(.done)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6)) {
                ForEach(1...48, id: \.self) { number in
                    let asset = "p\(number)"
                    Button { avatar = asset } label: {
                        Image(asset).resizable().scaledToFit().overlay {
                            if avatar == asset { Image("selectfill").resizable().scaledToFit().frame(width: 22) }
                        }
                    }.accessibilityLabel("Avatar \(number)")
                }
            }
            ArtworkButton("continuebtn", "Continue", "save-profile", 52) {
                session.saveProfile(name: name, avatar: avatar)
                close()
            }
        }
        .onAppear {
            name = session.profileName.isEmpty ? "Guest\(Int.random(in: 2145...9921))" : session.profileName
            avatar = session.avatar
        }
    }
}

private struct GameSetupScreen: View {
    let session: GameSession
    let computer: Bool
    let close: () -> Void
    @State private var players = false
    @State private var mode = RuleSet.classic
    @State private var rush = false
    @State private var count = 2
    @State private var first = Seat.indigo
    @State private var names = ["", "", "", ""]
    @State private var bots: Set<Int> = []
    @State private var discs = false
    @State private var replacement: MatchMode?

    private var number: Int { mode == .team || rush ? 4 : count }
    private var setup: MatchSetup {
        var resolved = names
        if computer { resolved[0] = "You" }
        for index in 1..<number where computer || bots.contains(index) {
            if resolved[index].isEmpty {
                resolved[index] = number == 2 ? "Computer" : "Computer \(index)"
            }
        }
        return MatchSetup(playerCount: number, mode: .classic, names: resolved, rules: mode,
                          firstSeat: first, computer: computer, botPlayers: bots, stylish: discs)
    }

    var body: some View {
        GamePanel(back: { if players { players = false } else { close() } }) {
            if players { playerPicker } else { modePicker }
        }
        .confirmationDialog("Replace the saved match?", isPresented: Binding(
            get: { replacement != nil }, set: { if !$0 { replacement = nil } }
        ), presenting: replacement) { choice in
            Button("Start new match", role: .destructive) { start(choice) }
        }
    }

    @ViewBuilder private var modePicker: some View {
        Text(computer ? "Computer" : "Pass and play").font(.game(26)).foregroundStyle(.yellow)
        Image("selectgametxt").resizable().scaledToFit().frame(height: 25)
        if computer {
            ArtworkButton(rush ? "computerclassicunselectedtab" : "computerclassicselectedtab",
                          "Classic", "Classic", 62) { rush = false }
            ArtworkButton(rush ? "computerrushselectedtab" : "computerrushunselectedtab",
                          "Rush Mode", "Rush Mode", 62) { rush = true }
        } else {
            ForEach(RuleSet.allCases, id: \.self) { rule in
                let stem = rule == .team ? "teamup" : rule.rawValue.lowercased()
                ArtworkButton(stem + (mode == rule ? "selectedtab" : "unselectedtab"),
                              rule.rawValue, rule.rawValue, 60) { mode = rule }
            }
            Image("choosetokentxt1").resizable().scaledToFit().frame(height: 22)
            HStack {
                ArtworkButton(discs ? "piecetype1unselected" : "piecetype1selected",
                              "Pins", "pins", 65) { discs = false }
                ArtworkButton(discs ? "piecetype2selected" : "piecetype2unselected",
                              "Discs", "discs", 65) { discs = true }
            }
        }
        ArtworkButton("nextbtn", "Next", "setup-next", 59) { players = true }
    }

    @ViewBuilder private var playerPicker: some View {
        if mode != .team && !rush {
            Image("selectplayerstxt").resizable().scaledToFit().frame(height: 23)
            HStack(spacing: 10) {
                ForEach(computer ? [2, 4] : [2, 3, 4], id: \.self) { value in
                    Button { count = value; session.click() } label: {
                        Text("\(value)P").font(.game(23)).frame(width: 69, height: 54)
                            .background { Image("npbtnbg").resizable().opacity(count == value ? 1 : 0.4) }
                    }.accessibilityLabel("\(value)").accessibilityIdentifier("\(value)")
                }
            }
        }
        Image("choosecolornnametxt").resizable().scaledToFit().frame(height: 24)
        HStack {
            ForEach([Seat.indigo, .coral, .jade, .gold], id: \.self) { seat in
                ArtworkButton(seat.pinAsset + (discs ? "-disc" : ""), seat.title, seat.title, 45) {
                    first = seat
                }.overlay(alignment: .bottomTrailing) {
                    if first == seat {
                        Image("selectfill").resizable().scaledToFit().frame(width: 21).allowsHitTesting(false)
                    }
                }
            }
        }
        if mode == .team {
            HStack {
                Text("Team 1").frame(maxWidth: .infinity)
                Text("Team 2").frame(maxWidth: .infinity)
            }.foregroundStyle(.yellow)
            ForEach(0...1, id: \.self) { row in
                HStack { player(row * 2); player(row * 2 + 1) }
            }
        } else {
            ForEach(0..<number, id: \.self) { player($0) }
        }
        HStack(spacing: 6) {
            ArtworkButton("gamemainplaybtn", "Play", "start-match", 55) { requestStart(.classic) }
            if !computer && mode == .classic {
                ArtworkButton("playonetokenoutbtn", "1 Token Out", "1 Token Out", 55) {
                    requestStart(.oneTokenOut)
                }
            }
        }
    }

    private func player(_ index: Int) -> some View {
        let seat = setup.seats[index]
        return HStack(spacing: 5) {
            Image(seat.pinAsset + (discs ? "-disc" : "")).resizable().scaledToFit().frame(width: 28, height: 38)
            if computer {
                Text(setup.names[index]).frame(maxWidth: .infinity, alignment: .leading)
            } else {
                TextField("Player \(index + 1)", text: $names[index])
                    .environment(\.colorScheme, .light).foregroundStyle(.black).font(.game(17))
                    .padding(8).background { Image("usernamebg").resizable() }
                    .accessibilityIdentifier("name-\(index)")
                if index > 0 && number > 2 && mode != .team {
                    ArtworkButton("botbtn", "Computer player \(index + 1)", "bot-\(index)", 44) {
                        if !bots.insert(index).inserted { bots.remove(index) }
                    }.opacity(bots.contains(index) ? 1 : 0.55)
                }
            }
        }
    }

    private func requestStart(_ choice: MatchMode) {
        if let existing = session.game, existing.phase != .finished { replacement = choice }
        else { start(choice) }
    }

    private func start(_ choice: MatchMode) {
        session.start(MatchSetup(playerCount: number, mode: choice, names: setup.names, rules: mode,
                                 firstSeat: first, computer: computer,
                                 botPlayers: mode == .team ? [] : bots, stylish: discs))
    }
}

struct ResultsScreen: View {
    let game: Game
    let session: GameSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase

    var body: some View {
        ZStack {
            GameBackdrop(asset: "homebg")
            if !reduceMotion {
                VictoryFireworks(playing: phase == .active).blendMode(.screen)
                    .ignoresSafeArea().allowsHitTesting(false).accessibilityHidden(true)
            }
            VStack(spacing: 14) {
                Image("congratsscrolliconwinnerlist").resizable().scaledToFit()
                    .accessibilityLabel("Congratulations").accessibilityIdentifier("match-results")
                ForEach(Array(game.standings.enumerated()), id: \.element) { index, seat in
                    let teamWin = seat.rawValue % 2 == game.turn.rawValue % 2
                    let rank = game.setup.rules == .team ? (teamWin ? 1 : 2) : index + 1
                    HStack(spacing: 8) {
                        Image("winner\(rank)number").resizable().scaledToFit().frame(width: 30, height: 34)
                        Image(seat.pinAsset).resizable().scaledToFit().frame(height: 38)
                        Text(game.setup.name(for: seat)).lineLimit(1).minimumScaleFactor(0.6)
                        Spacer()
                        if rank < 4 {
                            Image("listwinner\(rank)crown").resizable().scaledToFit().frame(width: 46)
                        }
                    }.font(.game(22)).padding(10).frame(height: 62)
                        .background { Image("loginbg2").resizable() }
                }
                HStack {
                    ArtworkButton("rmpmenubtn", "Home", "home", 56) { session.home() }
                    ArtworkButton("replaybtn", "Play again", "Play again", 56) { session.start(game.setup) }
                }
            }.padding(22)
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
