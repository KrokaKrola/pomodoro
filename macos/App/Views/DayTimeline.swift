import SwiftUI

/// Today as one list: recorded sessions and breaks, the current stage, then the rest of the cycle.
struct DayTimeline: View {
    private static let currentID = "current"

    @Environment(AppModel.self) private var model

    var body: some View {
        let items = past + [current] + upcoming

        ScrollViewReader { scroller in
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(items) { item in
                        TimelineRow(item: item, isFirst: item.id == items.first?.id, isLast: item.id == items.last?.id)
                            .transition(.opacity.combined(with: .scale(scale: 0.96)))
                    }
                }
                .animation(.smooth(duration: 0.5), value: items.map(\.id))
            }
            .scrollIndicators(.never)
            .padding(.horizontal, -8)
            .onAppear { scroller.scrollTo(Self.currentID, anchor: .center) }
            .onChange(of: items.map(\.id)) {
                withAnimation(.smooth(duration: 0.5)) { scroller.scrollTo(Self.currentID, anchor: .center) }
            }
        }
    }

    private var past: [TimelineItem] {
        let sessions = model.statistics.sessions(on: model.today).map { session in
            let paused = session.pausedMinutes > 0 ? ", paused \(session.pausedMinutes.hoursAndMinutes)" : ""
            return TimelineItem(
                id: session.id.uuidString, phase: .past, start: session.start,
                title: session.label.isEmpty ? "Focus" : session.label, isLabel: !session.label.isEmpty,
                detail: session.minutes.hoursAndMinutes + paused, note: session.note)
        }
        let breaks = model.statistics.breaks(on: model.today).map { record in
            TimelineItem(
                id: "break \(record.start.timeIntervalSinceReferenceDate)", phase: .past, start: record.start, title: record.stage.timelineTitle,
                detail: Int(record.end.timeIntervalSince(record.start)).minutesRoundedUp.hoursAndMinutes)
        }
        return (sessions + breaks).sorted { ($0.start ?? .distantPast) < ($1.start ?? .distantPast) }
    }

    private var current: TimelineItem {
        let engine = model.engine
        let minutes = engine.remainingSeconds.minutesRoundedUp
        let title = switch engine.stage {
        case .work: model.taskLabel.isEmpty ? "Focus \(engine.currentPomodoro)" : model.taskLabel
        default: engine.stage.timelineTitle
        }
        return TimelineItem(
            id: Self.currentID, phase: .current, start: engine.stageStartedAt,
            title: title, isLabel: engine.stage == .work && !model.taskLabel.isEmpty,
            detail: engine.status == .idle ? minutes.hoursAndMinutes : "\(minutes) min left")
    }

    /// Start times are known only while the timer runs, and move with every skip, pause or added minute.
    private var upcoming: [TimelineItem] {
        var start = model.engine.expectedEnd
        let steps = model.engine.upcoming
        return steps.enumerated().map { index, step in
            defer { start = start?.addingTimeInterval(TimeInterval(step.seconds)) }
            return TimelineItem(
                id: "\(steps.count - index) before the end", phase: .upcoming, start: start,
                title: step.session.map { "Focus \($0)" } ?? step.stage.timelineTitle,
                detail: step.seconds.minutesRoundedUp.hoursAndMinutes)
        }
    }
}

private extension Stage {
    var timelineTitle: String { self == .shortBreak ? "Break" : title }
}

private struct TimelineItem: Identifiable {
    enum Phase { case past, current, upcoming }

    let id: String
    let phase: Phase
    let start: Date?
    let title: String
    /// Written by the user and possibly long, so it gets the full width.
    var isLabel = false
    let detail: String
    var note = ""
}

private struct TimelineRow: View {
    @Environment(AppModel.self) private var model
    let item: TimelineItem
    let isFirst: Bool
    let isLast: Bool

    var body: some View {
        HStack(spacing: 10) {
            Text(time)
                .foregroundStyle(.secondary)
                .frame(width: 48, alignment: .trailing)
                .contentTransition(.numericText())
            rail
            VStack(alignment: .leading, spacing: 1) {
                Text(item.title)
                    .fontWeight(item.phase == .current ? .bold : .regular)
                    .foregroundStyle(item.phase == .upcoming ? .secondary : .primary)
                    .lineLimit(item.phase == .current ? 3 : 2)
                if item.isLabel { detail }
                if !item.note.isEmpty {
                    Text(item.note).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                }
            }
            .padding(.vertical, 6)
            Spacer(minLength: 4)
            if !item.isLabel { detail }
        }
        .padding(.leading, 2)
        .padding(.trailing, 10)
        .frame(minHeight: item.phase == .current ? 46 : 36)
        .background(.white.opacity(item.phase == .current ? 0.15 : 0), in: .rect(cornerRadius: 12))
        .help(item.phase == .upcoming ? "Estimate, if you don’t pause or skip" : item.note)
        .accessibilityElement(children: .combine)
    }

    private var detail: some View {
        Text(item.detail)
            .font(.callout)
            .foregroundStyle(item.phase == .current && !item.isLabel ? .primary : .secondary)
            .fixedSize()
    }

    private var time: String {
        guard let start = item.start else { return "" }
        let time = start.formatted(.dateTime.hour().minute())
        return item.phase == .upcoming ? "~\(time)" : time
    }

    private var rail: some View {
        ZStack {
            VStack(spacing: 0) {
                line(isVisible: !isFirst, isDone: item.phase != .upcoming)
                line(isVisible: !isLast, isDone: item.phase == .past)
            }
            switch item.phase {
            case .past: Circle().fill(.white).frame(width: 9)
            case .current:
                Circle().fill(.white).frame(width: 18)
                Circle().fill(model.engine.stage.shades.middle).frame(width: 8)
            case .upcoming:
                Circle().fill(model.engine.stage.shades.deep).stroke(.white.opacity(0.6), lineWidth: 1.5).frame(width: 9)
            }
        }
        .frame(width: 18)
    }

    private func line(isVisible: Bool, isDone: Bool) -> some View {
        Rectangle().fill(.white.opacity(!isVisible ? 0 : isDone ? 1 : 0.3)).frame(width: 2)
    }
}
