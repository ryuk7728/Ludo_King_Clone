import UIKit
import LudoCore
import SwiftUI
import CoreText

enum LudoTheme {
    static let accent = Color(red: 1, green: 0.83, blue: 0.1)
    static let background = Color(red: 0.02, green: 0.09, blue: 0.21)

    @MainActor static func loadFont() {
        guard let data = NSDataAsset(name: "rcbold")?.data,
              let provider = CGDataProvider(data: data as CFData),
              let font = CGFont(provider) else { return }
        CTFontManagerRegisterGraphicsFont(font, nil)
    }
}

extension Font {
    static func game(_ size: CGFloat) -> Font {
        .custom("RobotoCondensed-Bold", fixedSize: size)
    }
}

extension Seat {
    var pinAsset: String {
        switch self {
        case .coral: "pin-coral"
        case .jade: "pin-jade"
        case .gold: "pin-gold"
        case .indigo: "pin-indigo"
        }
    }
}

struct ArtworkButton: View {
    let image: String
    let title: String
    let id: String
    let height: CGFloat
    let action: () -> Void
    @Environment(GameSession.self) private var session

    init(_ image: String, _ title: String, _ id: String, _ height: CGFloat, action: @escaping () -> Void) {
        self.image = image
        self.title = title
        self.id = id
        self.height = height
        self.action = action
    }

    var body: some View {
        Button {
            session.click()
            action()
        } label: {
            Image(image).resizable().scaledToFit().frame(height: height)
                .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(GamePress())
        .accessibilityLabel(title)
        .accessibilityIdentifier(id)
    }
}

struct GamePress: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.scaleEffect(configuration.isPressed ? 0.94 : 1)
    }
}

struct GamePanel<Content: View>: View {
    let back: () -> Void
    var setup = false
    @ViewBuilder let content: () -> Content

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.black.opacity(0.65).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 14) { content() }
                    .padding(.horizontal, 18).padding(.vertical, 28)
                    .frame(maxWidth: setup ? 440 : 390)
                    .background { Image(setup ? "selectgamebg2" : "selectgamebg").resizable() }
                    .padding(.horizontal, setup ? 0 : 14).padding(.vertical, 56)
                    .frame(maxWidth: .infinity)
            }.scrollBounceBehavior(.basedOnSize)
            ArtworkButton("backbuttonmain", "Back", "back", 50, action: back)
        }
    }
}

struct GameBackdrop: View {
    let asset: String
    var body: some View {
        Image(asset).resizable().ignoresSafeArea().accessibilityHidden(true)
    }
}
