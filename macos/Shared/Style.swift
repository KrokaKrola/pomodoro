import SwiftUI

extension Stage {
    var tint: Color {
        switch self {
        case .work: Color(red: 0.91, green: 0.30, blue: 0.24)
        case .shortBreak: Color(red: 0.15, green: 0.68, blue: 0.38)
        case .longBreak: Color(red: 0.20, green: 0.55, blue: 0.86)
        }
    }
}

extension TimerStatus {
    var primaryActionTitle: String {
        switch self {
        case .idle: "Start"
        case .running: "Pause"
        case .paused: "Resume"
        }
    }

    var primaryActionSymbol: String {
        self == .running ? "pause.fill" : "play.fill"
    }
}

extension Int {
    /// 45 → "45m", 90 → "1.5h"
    var compactDuration: String {
        self < 60 ? "\(self)m" : (Double(self) / 60).formatted(.number.precision(.fractionLength(0...1))) + "h"
    }
    /// 75 → "1h 15m"
    var hoursAndMinutes: String {
        self < 60 ? "\(self)m" : self % 60 == 0 ? "\(self / 60)h" : "\(self / 60)h \(self % 60)m"
    }

    /// Seconds to minutes, so that a started minute counts.
    var minutesRoundedUp: Int { (self + 59) / 60 }
}
