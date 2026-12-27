nonisolated enum Stage: String, Codable {
    case work, shortBreak, longBreak

    var title: String {
        switch self {
        case .work: "Focus"
        case .shortBreak: "Short Break"
        case .longBreak: "Long Break"
        }
    }

    var isBreak: Bool { self != .work }
}
