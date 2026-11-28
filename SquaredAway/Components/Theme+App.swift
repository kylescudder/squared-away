import SwiftUI

/// App-only tokens. The board is always dark (a felt-and-ink look in both
/// appearances); the screen around it follows the system appearance.
extension Theme.Colors {
    static let board = Color(hex: 0x1E2433)
    static let boardCell = Color(hex: 0x2A3144)
    static let boardCellDark = Color(hex: 0x252B3C)
    static let boardLabel = Color.white.opacity(0.45)
    static let blocker = Color(hex: 0x0E1119)
    static let blockerRing = Color.white.opacity(0.18)
    static let valid = Color(hex: 0x7BC86C)
    static let invalid = Color(hex: 0xF26B5B)
    static let hint = Color.white
    static let dieFace = Color(hex: 0xF7F3EA)
    static let dieText = Color(hex: 0x1E2433)
}

extension PieceKind {
    /// Pieces are told apart by shape first. Colour is a second cue.
    var color: Color {
        switch self {
        case .dot: Color(hex: 0xF26B5B)
        case .domino: Color(hex: 0xF5901F)
        case .bar3: Color(hex: 0xEFDF5A)
        case .corner: Color(hex: 0x7BC86C)
        case .bar4: Color(hex: 0x2FB8A8)
        case .square: Color(hex: 0x4AA3F0)
        case .tee: Color(hex: 0xA877F0)
        case .ell: Color(hex: 0xEE79B5)
        case .zig: Color(hex: 0xC98A5B)
        }
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
