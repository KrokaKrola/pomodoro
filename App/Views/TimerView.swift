import SwiftUI

private enum TimerFocus {
    case background, textField
}

struct TimerView: View {
    static let widthForPanel: CGFloat = 760
    private static let panelWidth: CGFloat = 300
    private static let panelMargin: CGFloat = 14

    @Environment(AppModel.self) private var model
    @FocusState private var focus: TimerFocus?
    let isActive: Bool
    let isPanelVisible: Bool

    var body: some View {
        HStack(spacing: 0) {
            hero
                .disabled(!isActive)
                .padding(.horizontal, 44)
                .frame(maxWidth: 680, maxHeight: .infinity)
                .frame(maxWidth: .infinity)
            panel
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { focusableBackground }
        .defaultFocus($focus, .background)
        .task(id: isActive) { focus = isActive ? .background : nil }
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

    /// Stays in place and slides past the window edge: glass that is inserted or removed doesn't animate.
    private var panel: some View {
        let slot = Self.panelWidth + Self.panelMargin

        return TodayPanel()
            .frame(width: Self.panelWidth)
            .padding(.bottom, Self.panelMargin)
            .offset(x: isPanelVisible ? 0 : Self.panelMargin)
            .frame(width: isPanelVisible ? slot : 0, alignment: .leading)
            .opacity(isPanelVisible ? 1 : 0)
            .allowsHitTesting(isPanelVisible)
            .accessibilityHidden(!isPanelVisible)
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 0) {
            StageHeading()
            ClockFace()
                .geometryGroup()
                .padding(.bottom, 14)
            Group {
                if model.engine.canExtendFocus, let session = model.lastSessionID {
                    NoteField(sessionID: session, focus: $focus)
                } else {
                    TaskField(focus: $focus)
                }
            }
            SessionProgress()
                .padding(.top, 18)
                .padding(.bottom, 26)
            TimerControls()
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

// MARK: - Clock

struct StageHeading: View {
    @Environment(AppModel.self) private var model
    var font = Font.title2

    var body: some View {
        let engine = model.engine

        HStack(spacing: 8) {
            Text(engine.isExtension ? "Extra Focus" : engine.stage.title)
                .fontWeight(.semibold)
            Group {
                if model.pausedWhileAway {
                    Text("Paused while you were away")
                } else if engine.status == .paused {
                    Text("Paused")
                } else if engine.status == .running, let end = engine.expectedEnd {
                    Text("until \(end, format: .dateTime.hour().minute())")
                }
            }
            .foregroundStyle(.secondary)
        }
        .font(font)
        .monospacedDigit()
    }
}

private struct ClockFace: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Text(model.engine.clockText)
            .font(.system(size: 132, weight: .bold).width(.expanded))
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.4)
            .contentTransition(.numericText(countsDown: true))
            .animation(.snappy, value: model.engine.remainingSeconds)
            .opacity(model.engine.status == .paused ? 0.55 : 1)
            .animation(.smooth, value: model.engine.status)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct PresetMenu: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        let preferences = model.preferences.values

        Menu {
            ForEach(preferences.presets) { preset in
                Toggle("\(preset.displayName)  \(preset.work) / \(preset.shortBreak)", isOn: Binding {
                    preferences.preset?.id == preset.id
                } set: { _ in model.preferences.values.apply(preset) })
            }
            Divider()
            Button("Edit Presets…") {
                model.settingsNavigation.open(.presets)
                openWindow(id: PomodoroApp.settingsWindowID)
            }
        } label: {
            Text("\(preferences.preset?.displayName ?? "Custom")  \(preferences.workMins) / \(preferences.shortBreakMins)")
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
        .frame(height: TimerControls.height)
        .hoverHighlight(in: .capsule)
        .glassEffect(.regular.interactive(), in: .capsule)
        .fixedSize()
        .help("Focus and break length")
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

        VStack(alignment: .leading, spacing: 10) {
            PlainField(text: $model.labelDraft, prompt: "What are you working on?", focus: $focus, onSubmit: acceptHighlighted) {
                model.labelDraft = model.taskLabel
            }
            .onKeyPress(.downArrow) { moveHighlight(by: 1) }
            .onKeyPress(.upArrow) { moveHighlight(by: -1) }
            suggestionChips
                .frame(height: 28)
        }
        .onDisappear(perform: commit)
        .onChange(of: model.labelDraft) {
            highlighted = nil
            if model.labelDraft.count > Self.maxLength { model.labelDraft = String(model.labelDraft.prefix(Self.maxLength)) }
        }
        .onChange(of: focus) { if focus != .textField { commit() } }
    }

    private var suggestionChips: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 6) {
                ForEach(Array(suggestions.enumerated()), id: \.element) { index, label in
                    Button(label) {
                        model.labelDraft = label
                        focus = .background
                    }
                    .buttonStyle(ChipStyle(isHighlighted: index == highlighted))
                }
            }
        }
        .scrollIndicators(.never)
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
        VStack(alignment: .leading, spacing: 10) {
            PlainField(text: $note, prompt: "What did you get done?", focus: $focus) {}
            Button("Not done? Focus \(AppModel.extensionMinutes) more minutes", action: model.extendFocus)
                .buttonStyle(ChipStyle())
                .frame(height: 28)
        }
        .onAppear { note = model.statistics.sessions.last { $0.id == sessionID }?.note ?? "" }
        .onDisappear(perform: commit)
        .onChange(of: focus) { if focus != .textField { commit() } }
    }

    private func commit() {
        model.statistics.setNote(note.trimmingCharacters(in: .whitespacesAndNewlines), for: sessionID)
    }
}

struct ChipStyle: ButtonStyle {
    var isHighlighted = false
    @State private var isHovered = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .lineLimit(1)
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(.white.opacity(isHighlighted || isHovered || configuration.isPressed ? 0.32 : 0.15), in: .capsule)
            .contentShape(.capsule)
            .onHover { isHovered = $0 }
    }
}

private struct PlainField: View {
    private static let longText = 36

    @Binding var text: String
    let prompt: String
    @FocusState.Binding var focus: TimerFocus?
    var onSubmit: (() -> Void)?
    let onCancel: () -> Void

    var body: some View {
        TextField(prompt, text: $text, prompt: Text(prompt).foregroundStyle(.white.opacity(0.6)))
            .textFieldStyle(.plain)
            .labelsHidden()
            .font((text.count > Self.longText ? Font.title3 : .title).weight(.medium))
            .frame(height: 28)
            .hoverHighlight(in: .rect(cornerRadius: 12), color: .white.opacity(0.1), outset: CGSize(width: 10, height: 6))
            .tint(.white)
            .focused($focus, equals: .textField)
            .onSubmit { onSubmit?() ?? (focus = .background) }
            .onExitCommand {
                onCancel()
                focus = .background
            }
    }
}

// MARK: - Controls

struct TimerControls: View {
    static let height: CGFloat = 46

    @Environment(AppModel.self) private var model
    var isCompact = false
    var stop: (() -> Void)?

    var body: some View {
        let engine = model.engine

        GlassEffectContainer(spacing: 10) {
            HStack(spacing: 10) {
                Button(action: model.toggleTimer) {
                    Label(engine.status.primaryActionTitle, systemImage: engine.status.primaryActionSymbol)
                        .contentTransition(.symbolEffect(.replace))
                }
                .buttonStyle(PrimaryButtonStyle(stage: engine.stage))

                if engine.isAtCycleStart, !isCompact { PresetMenu() }
                if !engine.isAtCycleStart {
                    roundButton("Skip to the next stage", symbol: "forward.end.fill", action: engine.skip)
                        .dimmedWhenDisabled(!engine.canSkip)
                    roundButton("Stop and restart the cycle", symbol: "stop.fill", action: stop ?? model.requestStop)
                }
                if engine.status != .idle, !isCompact {
                    Spacer(minLength: 0)
                    roundButton("Remove 1 minute", symbol: "minus") { engine.adjust(bySeconds: -60) }
                        .dimmedWhenDisabled(!engine.canRemoveMinute)
                    roundButton("Add 1 minute", symbol: "plus") { engine.adjust(bySeconds: 60) }
                        .dimmedWhenDisabled(!engine.canAddMinute)
                }
            }
        }
        .animation(.smooth, value: engine.status)
        .animation(.smooth, value: engine.isAtCycleStart)
    }

    private func roundButton(_ title: String, symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.title3)
                .frame(width: Self.height, height: Self.height)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .hoverHighlight(in: .circle)
        .glassEffect(.regular.interactive(), in: .circle)
        .accessibilityLabel(title)
        .help(title)
    }
}

private struct PrimaryButtonStyle: ButtonStyle {
    let stage: Stage

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.title3.weight(.semibold))
            .foregroundStyle(stage.shades.middle)
            .frame(width: 136, height: TimerControls.height)
            .background(.white, in: .capsule)
            .contentShape(.capsule)
            .hoverHighlight(in: .capsule, color: stage.shades.middle.opacity(0.18))
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}
