import ActivityKit
import Foundation
import Observation
import os

@Observable
final class LiveActivity {
    typealias State = TimerActivityAttributes.ContentState
    private typealias TimerActivity = Activity<TimerActivityAttributes>

    private(set) var isShowing = false
    /// Starts with an activity left over from a crash, if any. `Activity` isn't Sendable, so tasks get its id.
    @ObservationIgnored private var activityID = TimerActivity.activities.first?.id
    @ObservationIgnored private var lastChange: Task<Void, Never>?
    /// Repeated requests get throttled, so a refusal lasts until the timer stops.
    @ObservationIgnored private var wasRefused = false

    func show(_ state: State) {
        let content = ActivityContent(state: state, staleDate: state.endDate)
        if let id = activityID, Self.isAlive(id) {
            enqueue { await Self.update(id, with: content) }
        } else if !wasRefused {
            do {
                activityID = try TimerActivity.request(attributes: TimerActivityAttributes(), content: content).id
            } catch {
                activityID = nil
                wasRefused = true
                Logger().notice("Live Activity unavailable: \(error)")
            }
        }
        isShowing = activityID != nil
    }

    func end() {
        wasRefused = false
        guard let id = activityID else { return }
        activityID = nil
        isShowing = false
        enqueue { await Self.end(id) }
    }

    /// Blocks briefly, because the process is about to exit.
    func endBeforeQuitting() {
        guard let id = activityID else { return }
        let ended = DispatchSemaphore(value: 0)
        Task.detached {
            await Self.end(id)
            ended.signal()
        }
        _ = ended.wait(timeout: .now() + 1)
    }

    private func enqueue(_ change: @escaping @Sendable () async -> Void) {
        let previous = lastChange
        lastChange = Task {
            await previous?.value
            await change()
        }
    }

    private static func isAlive(_ id: String) -> Bool {
        guard let state = TimerActivity.activities.first(where: { $0.id == id })?.activityState else { return false }
        return state == .active || state == .stale
    }

    @concurrent private static func update(_ id: String, with content: ActivityContent<State>) async {
        await TimerActivity.activities.first { $0.id == id }?.update(content)
    }

    @concurrent private static func end(_ id: String) async {
        await TimerActivity.activities.first { $0.id == id }?.end(nil, dismissalPolicy: .immediate)
    }
}
