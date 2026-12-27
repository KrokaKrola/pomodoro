import SwiftUI

extension Color {
    /// Data color for charts on the dark backdrop.
    static let chartAccent = Color(red: 1.0, green: 0.68, blue: 0.56)

    init(hex: UInt32) {
        self.init(
            red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

extension Stage {
    /// Bright, middle and deep shade. White text stays readable on all three.
    var shades: (bright: Color, middle: Color, deep: Color) {
        switch self {
        case .work: (Color(hex: 0xD9402F), Color(hex: 0x9E1F3D), Color(hex: 0x2E0C2C))
        case .shortBreak: (Color(hex: 0x138059), Color(hex: 0x0B5A58), Color(hex: 0x06222F))
        case .longBreak: (Color(hex: 0x2F62D8), Color(hex: 0x3B2F9E), Color(hex: 0x130D38))
        }
    }

    var gradient: LinearGradient {
        LinearGradient(colors: [shades.bright, shades.middle, shades.deep], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}
