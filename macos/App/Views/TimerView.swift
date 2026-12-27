import SwiftUI

private enum TimerFocus {
    case background, textField
}

struct TimerView: View {
    @Environment(AppModel.self) private var model
    @FocusState private var focus: TimerFocus?

    var body: some View {
        VStack(spacing: 24) {
            TimerDial(engine: model.engine)
                .frame(maxWidth: 300, maxHeight: 300)
            VStack(spacing: 10) {
                CycleIndicator(
                    stage: model.engine.stage,
                    currentPomodoro: model.engine.currentPomodoro,
                    sessionsPerCycle: model.preferences.values.cyclesBeforeLongBreak)
                statusLine
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .frame(height: 18)
            }
            Group {
                if model.engine.canExtendFocus, let session = model.lastSessionID {
                    NoteField(sessionID: session, focus: $focus)
                } else {
                    TaskField(focus: $focus)
                }
            }
            .frame(maxWidth: 320)
            .zIndex(1)
            TimerControls()
        }
        .padding(.horizontal, 32)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { focusableBackground }
        .defaultFocus($focus, .background)
        .task { focus = .background }
        .alert(
            alertTitle, isPresented: isConfirming, presenting: model.pendingConfirmation
        ) { confirmation in
            switch confirmation {
            case .stop:
                Button("Stop", role: .destructive) { model.confirm(.stop) }
            case .startWithoutLabel:
                Button("Start") { model.confirm(.startWithoutLabel) }
            }
            Button("Cancel", role: .cancel) {}
        } message: { confirmation in
            switch confirmation {
            case .stop: Text("The cycle restarts from the first focus session. Minutes already focused are kept.")
            case .startWithoutLabel: Text("This session won’t be listed under any task in Statistics.")
            }
        }
    }

    @ViewBuilder private var statusLine: some View {
        if model.pausedWhileAway {
            Label("Paused while you were away", systemImage: "figure.walk")
        } else if model.engine.canExtendFocus {
            Button("Not done? Focus \(AppModel.extensionMinutes) more minutes", action: model.extendFocus)
                .buttonStyle(.link)
                .foregroundStyle(.link)
        } else {
            Text("\(model.todayStats.pomodoros) of \(model.preferences.values.dailyGoal) today")
                .monospacedDigit()
        }
    }

    /// Keeps focus off the text field until it is clicked, and lets Space control the timer.
    private var focusableBackground: some View {
        Color.clear
            .contentShape(.rect)
            .focusable()
            .focusEffectDisabled()
            .focused($focus, equals: .background)
            .onKeyPress(.space) {
                model.toggleTimer()
                return .handled
            }
            .onTapGesture { focus = .background }
            .accessibilityHidden(true)
    }

    private var alertTitle: String {
        model.pendingConfirmation == .stop ? "Stop this session?" : "Start without a label?"
    }

    private var isConfirming: Binding<Bool> {
        Binding { model.pendingConfirmation != nil } set: { if !$0 { model.pendingConfirmation = nil } }
    }
}

// MARK: - Dial

private struct TimerDial: View {
    @Environment(AppModel.self) private var model
    let engine: TimerEngine
    private let ringWidth: CGFloat = 12

    var body: some View {
        ZStack {
            Circle()
                .stroke(.primary.opacity(0.07), lineWidth: ringWidth)
            Circle()
                .trim(from: 0, to: engine.fractionRemaining)
                .stroke(engine.stage.tint.gradient, style: StrokeStyle(lineWidth: ringWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .shadow(color: engine.stage.tint.opacity(engine.status == .running ? 0.5 : 0), radius: 14)
                .animation(.linear(duration: 0.5), value: engine.fractionRemaining)
                .animation(.smooth, value: engine.status)

            VStack(spacing: 4) {
                Text(engine.isExtension ? "Extra Focus" : engine.stage.title)
                    .font(.headline)
                    .foregroundStyle(engine.stage.tint)
                Text(engine.clockText)
                    .font(.system(size: 66, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.snappy, value: engine.remainingSeconds)
                Group {
                    if engine.status == .idle {
                        PresetMenu()
                    } else {
                        adjustButtons
                    }
                }
                .frame(height: 32)
            }
        }
        .padding(ringWidth / 2)
        .aspectRatio(1, contentMode: .fit)
    }

    private var adjustButtons: some View {
        GlassEffectContainer(spacing: 12) {
            HStack(spacing: 12) {
                adjustButton("Remove 1 minute", symbol: "minus", seconds: -60)
                    .disabled(!engine.canRemoveMinute)
                adjustButton("Add 1 minute", symbol: "plus", seconds: 60)
                    .disabled(!engine.canAddMinute)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
        }
    }

    private func adjustButton(_ title: String, symbol: String, seconds: Int) -> some View {
        Button { engine.adjust(bySeconds: seconds) } label: {
            Image(systemName: symbol).frame(width: 14, height: 14)
        }
        .accessibilityLabel(title)
        .help(title)
    }
}

private struct PresetMenu: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let preferences = model.preferences.values

        Menu {
            ForEach(DurationPreset.all) { preset in
                Toggle("\(preset.name)  \(preset.work) / \(preset.shortBreak)", isOn: Binding {
                    preferences.preset == preset
                } set: { _ in model.preferences.values.apply(preset) })
            }
            Divider()
            SettingsLink { Text("Custom…") }
        } label: {
            Text("\(preferences.preset?.name ?? "Custom")  \(preferences.workMins) / \(preferences.shortBreakMins)")
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .font(.callout)
        .padding(.horizontal, 12)
        .padding(.vertical, 5)
        .glassEffect(.regular.interactive(), in: .capsule)
        .fixedSize()
        .help("Focus and break length")
    }
}

struct CycleIndicator: View {
    let stage: Stage
    let currentPomodoro: Int
    let sessionsPerCycle: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(1...max(1, sessionsPerCycle), id: \.self) { number in
                let isActive = number == currentPomodoro && stage == .work
                dot(isLit: isDone(number) || isActive, .work, width: isActive ? 26 : 8, height: 8)
                if number < sessionsPerCycle {
                    dot(isLit: isDone(number), .shortBreak, width: 5, height: 5)
                }
            }
            dot(isLit: stage == .longBreak, .longBreak, width: 22, height: 5)
        }
        .animation(.smooth, value: currentPomodoro)
        .animation(.smooth, value: stage)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(stage.title), session \(min(currentPomodoro, sessionsPerCycle)) of \(sessionsPerCycle)")
    }

    private func dot(isLit: Bool, _ stage: Stage, width: CGFloat, height: CGFloat) -> some View {
        Capsule()
            .fill(isLit ? AnyShapeStyle(stage.tint) : AnyShapeStyle(.primary.opacity(0.12)))
            .frame(width: width, height: height)
    }

    /// `currentPomodoro` advances when focus ends, so this also covers the break that follows.
    private func isDone(_ number: Int) -> Bool {
        stage == .longBreak || number < currentPomodoro
    }
}

// MARK: - Text fields

private struct TaskField: View {
    private static let maxLength = 60
    private static let maxSuggestions = 4

    @Environment(AppModel.self) private var model
    @FocusState.Binding var focus: TimerFocus?
    @State private var highlighted: Int?

    private var suggestions: [String] {
        focus == .textField ? model.statistics.suggestions(for: model.labelDraft, limit: Self.maxSuggestions) : []
    }

    var body: some View {
        @Bindable var model = model

        GlassField(symbol: "tag", text: $model.labelDraft, prompt: "What are you working on?", focus: $focus, onSubmit: acceptHighlighted) {
            model.labelDraft = model.taskLabel
        }
        .onKeyPress(.downArrow) { moveHighlight(by: 1) }
        .onKeyPress(.upArrow) { moveHighlight(by: -1) }
        .overlay(alignment: .bottom) {
            if !suggestions.isEmpty {
                suggestionList.offset(y: -46)
            }
        }
        .onDisappear(perform: commit)
        .onChange(of: model.labelDraft) {
            highlighted = nil
            if model.labelDraft.count > Self.maxLength { model.labelDraft = String(model.labelDraft.prefix(Self.maxLength)) }
        }
        .onChange(of: focus) { if focus != .textField { commit() } }
    }

    private var suggestionList: some View {
        VStack(spacing: 0) {
            ForEach(Array(suggestions.enumerated()), id: \.element) { index, label in
                Button {
                    model.labelDraft = label
                    focus = .background
                } label: {
                    Text(label)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(.primary.opacity(index == highlighted ? 0.12 : 0), in: .rect(cornerRadius: 10))
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .onHover { if $0 { highlighted = index } }
            }
        }
        .padding(6)
        .background(.regularMaterial, in: .rect(cornerRadius: 16))
        .shadow(color: .black.opacity(0.18), radius: 16, y: 6)
    }

    private func moveHighlight(by step: Int) -> KeyPress.Result {
        guard !suggestions.isEmpty else { return .ignored }
        let next = highlighted.map { $0 + step } ?? (step > 0 ? 0 : suggestions.count - 1)
        highlighted = suggestions.indices.contains(next) ? next : nil
        return .handled
    }

    private func acceptHighlighted() {
        if let highlighted, suggestions.indices.contains(highlighted) { model.labelDraft = suggestions[highlighted] }
        focus = .background
    }

    private func commit() {
        highlighted = nil
        model.commitLabelDraft()
    }
}

private struct NoteField: View {
    @Environment(AppModel.self) private var model
    let sessionID: FocusSession.ID
    @FocusState.Binding var focus: TimerFocus?
    @State private var note = ""

    var body: some View {
        GlassField(symbol: "square.and.pencil", text: $note, prompt: "What did you get done?", focus: $focus) {}
            .onAppear { note = model.statistics.sessions.last { $0.id == sessionID }?.note ?? "" }
            .onDisappear(perform: commit)
            .onChange(of: focus) { if focus != .textField { commit() } }
    }

    private func commit() {
        model.statistics.setNote(note.trimmingCharacters(in: .whitespacesAndNewlines), for: sessionID)
    }
}

private struct GlassField: View {
    let symbol: String
    @Binding var text: String
    let prompt: String
    @FocusState.Binding var focus: TimerFocus?
    var onSubmit: (() -> Void)?
    let onCancel: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: symbol)
                .foregroundStyle(.secondary)
            TextField(prompt, text: $text, prompt: Text(prompt))
                .textFieldStyle(.plain)
                .labelsHidden()
                .focused($focus, equals: .textField)
                .onSubmit { onSubmit?() ?? (focus = .background) }
                .onExitCommand {
                    onCancel()
                    focus = .background
                }
            if focus == .textField, !text.isEmpty {
                Button("Clear", systemImage: "xmark.circle.fill") { text = "" }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .glassEffect(.regular, in: .capsule)
    }
}

// MARK: - Controls

struct TimerControls: View {
    @Environment(AppModel.self) private var model
    var stop: (() -> Void)?

    var body: some View {
        let engine = model.engine

        GlassEffectContainer(spacing: 14) {
            HStack(spacing: 14) {
                if !engine.isAtCycleStart {
                    Button("Stop", systemImage: "stop.fill", action: stop ?? model.requestStop)
                        .labelStyle(.iconOnly)
                        .buttonStyle(.glass)
                        .buttonBorderShape(.circle)
                        .help("Stop and restart the cycle")
                }
                Button(action: model.toggleTimer) {
                    Label(engine.status.primaryActionTitle, systemImage: engine.status.primaryActionSymbol)
                        .contentTransition(.symbolEffect(.replace))
                        .frame(minWidth: 110)
                }
                .buttonStyle(.glassProminent)
                .buttonBorderShape(.capsule)
                .tint(engine.stage.tint)

                if !engine.isAtCycleStart {
                    Button("Skip", systemImage: "forward.end.fill", action: engine.skip)
                        .labelStyle(.iconOnly)
                        .buttonStyle(.glass)
                        .buttonBorderShape(.circle)
                        .disabled(!engine.canSkip)
                        .help("Skip to the next stage")
                }
            }
            .controlSize(.extraLarge)
        }
        .animation(.smooth, value: engine.isAtCycleStart)
    }
}
