import LudoCore
import SwiftUI

enum LudoTheme {
    static let ink = Color(red: 0.055, green: 0.09, blue: 0.13)
    static let panel = Color(red: 0.105, green: 0.15, blue: 0.205)
    static let line = Color.white.opacity(0.14)
    static let muted = Color(red: 0.69, green: 0.75, blue: 0.82)
    static let accent = Color(red: 0.62, green: 0.92, blue: 0.81)
    static let background = LinearGradient(
        colors: [Color(red: 0.12, green: 0.18, blue: 0.24), ink],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )
}

extension Seat {
    var tint: Color {
        switch self {
        case .coral: Color(red: 0.94, green: 0.11, blue: 0.15)
        case .jade: Color(red: 0.01, green: 0.65, blue: 0.28)
        case .gold: Color(red: 1.00, green: 0.86, blue: 0.08)
        case .indigo: Color(red: 0.15, green: 0.67, blue: 0.95)
        }
    }

    var pinAsset: String {
        switch self {
        case .coral: "pin-coral"
        case .jade: "pin-jade"
        case .gold: "pin-gold"
        case .indigo: "pin-indigo"
        }
    }
}

struct PrimaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(LudoTheme.ink)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(LudoTheme.accent, in: RoundedRectangle(cornerRadius: 16))
            .opacity(configuration.isPressed ? 0.72 : 1)
    }
}

struct SecondaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(LudoTheme.panel, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(LudoTheme.line))
            .opacity(configuration.isPressed ? 0.72 : 1)
    }
}
