import SwiftUI
import WidgetKit

@main
struct PomodoroWidgets: WidgetBundle {
    var body: some Widget {
        TimerActivityWidget()
        TodayWidget()
    }
}

struct TimerActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TimerActivityAttributes.self) { context in
            ExpandedTimer(state: context.state, hasEnded: context.isStale)
                .padding()
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.bottom) { ExpandedTimer(state: context.state, hasEnded: context.isStale) }
            } compactLeading: {
                TimerRing(state: context.state)
            } compactTrailing: {
                RemainingTime(state: context.state, hasEnded: context.isStale)
                    .foregroundStyle(context.state.stage.tint)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 40, alignment: .trailing)
            } minimal: {
                TimerRing(state: context.state)
            }
            .keylineTint(context.state.stage.tint)
        }
    }
}

private struct ExpandedTimer: View {
    let state: TimerActivityAttributes.ContentState
    let hasEnded: Bool

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(state.stage.title)
                    .font(.headline)
                    .foregroundStyle(state.stage.tint)
                RemainingTime(state: state, hasEnded: hasEnded)
                    .font(.system(.largeTitle, design: .rounded, weight: .medium))
                if !state.taskLabel.isEmpty {
                    Text(state.taskLabel)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 0)
            if !hasEnded {
                Button(intent: ToggleTimerIntent()) {
                    Label(state.endDate == nil ? "Resume" : "Pause", systemImage: state.endDate == nil ? "play.fill" : "pause.fill")
                }
                .tint(state.stage.tint)
                Button(intent: SkipStageIntent()) {
                    Label("Skip", systemImage: "forward.end.fill")
                }
            }
        }
        .labelStyle(.iconOnly)
        .buttonBorderShape(.circle)
        .controlSize(.large)
    }
}

private struct RemainingTime: View {
    let state: TimerActivityAttributes.ContentState
    /// Only seen after a crash: a running app replaces or ends the activity on time.
    let hasEnded: Bool

    var body: some View {
        Group {
            if hasEnded {
                Text("Ended")
            } else if let interval = state.runningInterval {
                Text(timerInterval: interval, countsDown: true, showsHours: false)
            } else {
                Text(Duration.seconds(state.remainingSeconds), format: .time(pattern: .minuteSecond(padMinuteToLength: 2)))
            }
        }
        .monospacedDigit()
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }
}

private struct TimerRing: View {
    let state: TimerActivityAttributes.ContentState

    var body: some View {
        Group {
            if let interval = state.runningInterval {
                ProgressView(timerInterval: interval, countsDown: true) {} currentValueLabel: {}
            } else {
                ProgressView(value: Double(state.remainingSeconds), total: Double(max(1, state.totalSeconds)))
            }
        }
        .progressViewStyle(.circular)
        .tint(state.stage.tint)
        .accessibilityLabel(state.stage.title)
    }
}
