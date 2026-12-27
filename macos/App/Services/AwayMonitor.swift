import CoreGraphics
import Foundation

/// Reports when the keyboard and mouse go quiet, and when the user is back.
final class AwayMonitor {
    var onAway: ((_ idleSeconds: Int) -> Void)?
    var onReturn: (() -> Void)?
    private var timer: Timer?
    private var isAway = false

    func watch(limitSeconds: Int) {
        stop()
        let interval: TimeInterval = 5
        timer = .scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.check(limitSeconds) }
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        isAway = false
    }

    private func check(_ limitSeconds: Int) {
        let idle = Int(Self.secondsSinceLastInput)
        if !isAway, idle >= limitSeconds {
            isAway = true
            onAway?(idle)
        } else if isAway, idle < limitSeconds {
            stop()
            onReturn?()
        }
    }

    private static var secondsSinceLastInput: TimeInterval {
        let anyInput = CGEventType(rawValue: ~0)!
        return CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: anyInput)
    }
}
