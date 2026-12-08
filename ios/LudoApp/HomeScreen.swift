import LudoCore
import SwiftUI

struct HomeScreen: View {
    let session: GameSession
    @State private var setup = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Table Ludo")
                        .font(.system(.largeTitle, design: .rounded, weight: .heavy))
                        .accessibilityAddTraits(.isHeader)
                    Text("Offline pass-and-play for 2–4 players.")
                        .font(.subheadline)
                        .foregroundStyle(LudoTheme.muted)
                }
                .padding(.top, 28)

                BoardArtwork(active: Set(Seat.allCases))
                    .aspectRatio(1, contentMode: .fit)
                    .frame(maxWidth: 286)
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                    .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(LudoTheme.line))
                    .rotationEffect(.degrees(-7))
                    .shadow(color: .black.opacity(0.3), radius: 20, y: 14)
                    .padding(.vertical, 26)
                    .frame(maxWidth: .infinity)
                    .accessibilityHidden(true)

                VStack(spacing: 12) {
                    if let game = session.game {
                        Button(game.phase == .finished ? "View results" : "Resume match", action: session.resume)
                            .buttonStyle(PrimaryButton())
                            .accessibilityIdentifier("resume-match")
                    }
                    Button("New match") { setup = true }
                        .buttonStyle(SecondaryButton())
                        .accessibilityIdentifier("new-match")
                }
            }
            .frame(maxWidth: 450)
            .padding(.horizontal, 28)
            .padding(.bottom, 28)
            .frame(maxWidth: .infinity)
        }
        .sheet(isPresented: $setup) {
            SetupScreen(session: session)
        }
    }
}

struct SetupScreen: View {
    let session: GameSession
    @Environment(\.dismiss) private var dismiss
    @State private var playerCount = 2
    @State private var mode: MatchMode = .classic
    @State private var names = ["", "", "", ""]
    @State private var confirmReplace = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Players") {
                    Picker("Number of players", selection: $playerCount) {
                        ForEach(2...4, id: \.self) { Text("\($0)").tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("player-count")

                    ForEach(0..<playerCount, id: \.self) { index in
                        TextField("Player \(index + 1)", text: $names[index])
                            .textInputAutocapitalization(.words)
                            .accessibilityIdentifier("name-\(index)")
                    }
                }
                Section {
                    Picker("Starting mode", selection: $mode) {
                        ForEach(MatchMode.allCases, id: \.self) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("starting-mode")
                } header: {
                    Text("Starting mode")
                } footer: {
                    Text(mode == .classic ? "All tokens start in their yards." :
                        "Each player starts with one token on their start square.")
                }
                Section {
                    Button("Start match") {
                        if let game = session.game, game.phase != .finished {
                            confirmReplace = true
                        } else {
                            start()
                        }
                    }
                    .buttonStyle(PrimaryButton())
                    .listRowBackground(Color.clear)
                    .accessibilityIdentifier("start-match")
                }
            }
            .scrollContentBackground(.hidden)
            .background(LudoTheme.background)
            .navigationTitle("New match")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .confirmationDialog("Replace the saved match?", isPresented: $confirmReplace, titleVisibility: .visible) {
                Button("Start new match", role: .destructive, action: start)
                Button("Keep saved match", role: .cancel) {}
            }
        }
    }

    private func start() {
        session.start(MatchSetup(playerCount: playerCount, mode: mode, names: names))
        dismiss()
    }
}

struct ResultsScreen: View {
    let game: Game
    let session: GameSession

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Match results")
                    .font(.system(.largeTitle, design: .rounded, weight: .heavy))
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("match-results")
                ForEach(Array(game.standings.enumerated()), id: \.element) { rank, seat in
                    HStack(spacing: 14) {
                        Text("\(rank + 1)")
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(seat.tint)
                            .frame(width: 34)
                        Text(game.setup.name(for: seat))
                            .font(.headline)
                        Spacer()
                        if rank == 0 {
                            Text("Winner").font(.subheadline).foregroundStyle(LudoTheme.accent)
                        }
                    }
                    .padding(14)
                    .background(LudoTheme.panel, in: RoundedRectangle(cornerRadius: 14))
                }
                Button("Play again") { session.start(game.setup) }
                    .buttonStyle(PrimaryButton())
                Button("Home", action: session.home)
                    .buttonStyle(SecondaryButton())
            }
            .frame(maxWidth: 450)
            .padding(24)
            .frame(maxWidth: .infinity)
        }
    }
}
