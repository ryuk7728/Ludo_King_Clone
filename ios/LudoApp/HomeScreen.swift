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
            Text("Ludo").font(.game(42)).foregroundStyle(.yellow).shadow(color: .black, radius: 3, y: 3)
        }.accessibilityElement(children: .combine)
    }

    private var lobby: some View {
        GeometryReader { proxy in
            let width = min(proxy.size.width, proxy.size.height * 0.55)
            let tile = width * 0.285
            VStack(spacing: 0) {
                header.frame(height: width * 0.23518)
                HStack(alignment: .top) {
                    ArtworkButton("exitfromapp", "Guest screen", "guest-screen", 53) { page = .welcome }
                    Spacer()
                    VStack(spacing: -4) {
                        ArtworkButton("settings", "Settings", "settings", 53) { page = .settings }
                        ArtworkButton("friends", "Friends", "friends", 53) { unavailable = true }
                    }
                }.frame(height: 68, alignment: .top)
                Grid(horizontalSpacing: width * 0.10, verticalSpacing: width * 0.055) {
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
                    Button { session.resume() } label: {
                        Text(game.phase == .finished ? "View results" : "Resume Game")
                            .font(.game(21))
                            .foregroundStyle(LudoTheme.background)
                            .frame(width: width * 0.67, height: 52)
                            .background(LudoTheme.accent, in: RoundedRectangle(cornerRadius: 20))
                            .overlay { RoundedRectangle(cornerRadius: 20).stroke(.yellow, lineWidth: 2) }
                    }
                    .buttonStyle(GamePress())
                    .accessibilityIdentifier("resume-match")
                    .padding(.top, 14)
                    if game.phase != .finished {
                        Text(turnSummary(game))
                            .font(.game(16)).lineLimit(1).minimumScaleFactor(0.7)
                            .padding(.top, 8)
                            .accessibilityIdentifier("saved-turn")
                    }
                } else {
                    ZStack {
                        ArtworkButton("tmnt", "Tournament", "tournament", 70) { unavailable = true }
                        ArtworkButton("snakesbtn", "Snakes", "snakes", 70) { unavailable = true }
                            .offset(x: width * 0.29)
                    }
                }
                Spacer(minLength: 0)
                Text("Ludo").font(.game(15)).shadow(color: .black, radius: 2, y: 1)
            }.frame(width: width, height: proxy.size.height).frame(maxWidth: .infinity)
        }
    }

    private func turnSummary(_ game: Game) -> String {
        let name = game.setup.name(for: game.turn)
        switch game.phase {
        case .roll: return "\(name) · Roll the die"
        case .choose(let value): return "\(name) · Rolled \(value) · Choose a token"
        case .finished: return ""
        }
    }

    private func tileButton(_ image: String, _ label: String, _ id: String, _ width: CGFloat,
                            action: @escaping () -> Void) -> some View {
        Button { session.click(); action() } label: {
            Image(image).resizable().scaledToFit().frame(width: width, height: width)
                .contentShape(Rectangle())
        }.buttonStyle(GamePress()).accessibilityLabel(label).accessibilityIdentifier(id)
    }

    private var header: some View {
        ZStack(alignment: .top) {
            Image("topheader").resizable()
            HStack(alignment: .top, spacing: 4) {
                Button { page = .stats } label: {
                    VStack(spacing: 1) {
                        Image(session.avatar).resizable().scaledToFill().frame(width: 55, height: 55)
                            .clipped().overlay { Image("avatarbg").resizable() }
                            .overlay(alignment: .topLeading) {
                                Text("1").font(.game(12)).foregroundStyle(.black)
                                    .frame(width: 20, height: 20)
                                    .background { Image("xpstar").resizable() }.offset(x: -6, y: -5)
                            }
                        Text(session.profileName).lineLimit(1).font(.game(13)).minimumScaleFactor(0.72)
                            .frame(width: 63)
                    }
                }.accessibilityLabel("Profile and statistics").accessibilityIdentifier("profile")
                HStack(spacing: 4) {
                    Image("coins").resizable().scaledToFit().frame(width: 29)
                    Text("1,000")
                    Spacer()
                    ArtworkButton("shop", "Shop", "shop", 34) { unavailable = true }
                    Spacer()
                    Text("100")
                    Image("diamond").resizable().scaledToFit().frame(width: 22)
                }.font(.game(16)).frame(height: 20)
                    .background { Image("coinndiamondlayoutbg").resizable() }
                ArtworkButton("inventory", "Inventory", "inventory", 64) { unavailable = true }
            }.padding(.horizontal, 4).padding(.top, 8).frame(maxHeight: .infinity, alignment: .top)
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
        if computer { resolved[0] = session.profileName }
        for index in 1..<number where computer || bots.contains(index) {
            if resolved[index].isEmpty {
                resolved[index] = number == 2 ? "Computer" : "Computer \(index)"
            }
        }
        return MatchSetup(playerCount: number, mode: .classic, names: resolved, rules: mode,
                          firstSeat: first, computer: computer, botPlayers: bots, stylish: discs)
    }

    var body: some View {
        GamePanel(back: { if players { players = false } else { close() } }, setup: true) {
            if players { playerPicker } else { modePicker }
        }
        .confirmationDialog("Replace the saved match?", isPresented: Binding(
            get: { replacement != nil }, set: { if !$0 { replacement = nil } }
        ), presenting: replacement) { choice in
            Button("Start new match", role: .destructive) { start(choice) }
        }
    }

    @ViewBuilder private var modePicker: some View {
        if computer {
            Text("Computer").font(.game(26)).foregroundStyle(.yellow)
            Image("selectgametxt").resizable().scaledToFit().frame(height: 25)
            ArtworkButton(rush ? "computerclassicunselectedtab" : "computerclassicselectedtab",
                          "Classic", "Classic", 62) { rush = false }
            ArtworkButton(rush ? "computerrushselectedtab" : "computerrushunselectedtab",
                          "Rush Mode", "Rush Mode", 62) { rush = true }
        } else {
            VStack(spacing: 10) {
                Image("choosetokentxt1").resizable().scaledToFit().frame(height: 23)
                HStack(spacing: 14) {
                    ArtworkButton(discs ? "piecetype1unselected" : "piecetype1selected",
                                  "Pins", "pins", 74) { discs = false }
                    ArtworkButton(discs ? "piecetype2selected" : "piecetype2unselected",
                                  "Discs", "discs", 74) { discs = true }
                }
            }.frame(maxWidth: .infinity).padding(.vertical, 16)
                .background { Image("choosetokenbg").resizable() }
            Image("selectgametxt").resizable().scaledToFit().frame(height: 26)
            ForEach([RuleSet.classic, .team, .quick], id: \.self) { rule in
                let stem = rule == .team ? "teamup" : rule.rawValue.lowercased()
                ArtworkButton(stem + (mode == rule ? "selectedtab" : "unselectedtab"),
                              rule.rawValue, rule.rawValue, 88) { mode = rule }
            }
        }
        ArtworkButton("nextbtn", "Next", "setup-next", 50) { players = true }
    }

    @ViewBuilder private var playerPicker: some View {
        Image("choosecolornnametxt").resizable().scaledToFit().frame(height: 23)
        HStack(spacing: 12) {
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
            ForEach(0..<number, id: \.self) { player($0).frame(maxWidth: 290) }
        }
        if mode != .team && !rush {
            HStack(spacing: 12) {
                ForEach(computer ? [2, 4] : [2, 3, 4], id: \.self) { value in
                    Button { count = value; session.click() } label: {
                        Text("\(value)P").font(.game(23)).frame(width: 76, height: 60)
                            .background { Image("npbtnbg").resizable().opacity(count == value ? 1 : 0.55) }
                    }.accessibilityLabel("\(value)").accessibilityIdentifier("\(value)")
                }
            }
        }
        VStack(spacing: -4) {
            ArtworkButton("gamemainplaybtn", "Play", "start-match", 65) { requestStart(.classic) }
            if !computer && mode == .classic {
                ArtworkButton("playonetokenoutbtn", "1 Token Out", "1 Token Out", 102) {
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
    @State private var bannerShown = false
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
                    .scaleEffect(bannerShown || reduceMotion ? 1 : 0.88)
                    .offset(y: bannerShown || reduceMotion ? 0 : -18)
                    .opacity(bannerShown || reduceMotion ? 1 : 0)
                    .onAppear {
                        bannerShown = true
                    }
                    .animation(reduceMotion ? nil : .spring(duration: 0.42, bounce: 0.22), value: bannerShown)
                    .overlay {
                        if !reduceMotion {
                            BannerGlints(bannerShown: bannerShown)
                        }
                    }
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
                        .offset(y: bannerShown || reduceMotion ? 0 : 14)
                        .opacity(bannerShown || reduceMotion ? 1 : 0)
                        .animation(reduceMotion ? nil : .easeOut(duration: 0.26)
                            .delay(0.16 + 0.085 * Double(index)), value: bannerShown)
                }
                HStack {
                    ArtworkButton("rmpmenubtn", "Home", "home", 56) { session.home() }
                    ArtworkButton("replaybtn", "Play again", "Play again", 56) { session.start(game.setup) }
                }
            }.padding(22)
        }
    }
}

private struct BannerGlints: View {
    let bannerShown: Bool
    private let positions: [CGFloat] = [0.12, 0.32, 0.7, 0.88]

    var body: some View {
        GeometryReader { proxy in
            ForEach(0..<4, id: \.self) { i in
                Image(systemName: "sparkle")
                    .font(.system(size: i.isMultiple(of: 2) ? 18 : 13))
                    .foregroundStyle(.white)
                    .shadow(color: .yellow, radius: 4)
                    .scaleEffect(bannerShown ? 1 : 0)
                    .rotationEffect(.degrees(bannerShown ? 90 : 0))
                    .position(x: proxy.size.width * positions[i],
                              y: proxy.size.height * (i.isMultiple(of: 2) ? 0.25 : 0.75))
                    .animation(.spring(duration: 0.36, bounce: 0.35)
                        .delay(0.21 + 0.07 * Double(i)), value: bannerShown)
            }
        }.allowsHitTesting(false).accessibilityHidden(true)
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
