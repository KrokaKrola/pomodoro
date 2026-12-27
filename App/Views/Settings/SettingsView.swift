import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @State private var query = ""
    @FocusState private var isSidebarFocused: Bool

    var body: some View {
        let navigation = model.settingsNavigation

        NavigationSplitView(columnVisibility: .constant(.all)) {
            sidebar
                .searchable(text: $query, placement: .sidebar, prompt: "Search")
                .toolbar(removing: .sidebarToggle)
                .navigationSplitViewColumnWidth(220)
        } detail: {
            SettingsPageView(page: navigation.page)
                .id(navigation.page)
                .navigationTitle(navigation.page.title)
                .toolbar {
                    ToolbarItemGroup(placement: .navigation) {
                        Button("Back", systemImage: "chevron.left", action: navigation.goBack)
                            .disabled(!navigation.canGoBack)
                        Button("Forward", systemImage: "chevron.right", action: navigation.goForward)
                            .disabled(!navigation.canGoForward)
                    }
                }
                .toolbar(removing: .title)
        }
        .frame(width: 715)
        .frame(minHeight: 460, idealHeight: 620, maxHeight: .infinity)
    }

    private var sidebar: some View {
        List(selection: Binding<SettingsPage?> {
            model.settingsNavigation.page.sidebarPage
        } set: { if let page = $0 { model.settingsNavigation.open(page) } }) {
            ForEach(visibleGroups, id: \.self) { group in
                Section {
                    ForEach(group, id: \.self) { page in
                        Label { Text(page.title) } icon: { SettingsIcon(page: page, size: 20) }
                    }
                }
            }
        }
        .focused($isSidebarFocused)
        .task { isSidebarFocused = true }
        .overlay {
            if visibleGroups.isEmpty { ContentUnavailableView.search(text: query) }
        }
    }

    private var visibleGroups: [[SettingsPage]] {
        guard !query.isEmpty else { return SettingsPage.sidebarGroups }
        let found = SettingsPage.sidebarGroups.joined().filter { $0.matches(query) }
        return found.isEmpty ? [] : [found]
    }
}

private struct SettingsPageView: View {
    let page: SettingsPage

    var body: some View {
        Form {
            Section { SettingsHeader(page: page) }
            switch page {
            case .general: GeneralSettings()
            case .timer: TimerSettings()
            case .presets: PresetList()
            case let .preset(id): PresetEditor(id: id)
            case .focus: FocusSettings()
            case .notifications: NotificationSettings()
            case .menuBar: MenuBarSettings()
            }
        }
        .formStyle(.grouped)
    }
}

private struct SettingsHeader: View {
    let page: SettingsPage

    var body: some View {
        VStack(spacing: 6) {
            SettingsIcon(page: page, size: 50)
                .padding(.bottom, 4)
            Text(page.title)
                .font(.title2.bold())
            Text(page.summary)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
    }
}

struct SettingsIcon: View {
    let page: SettingsPage
    let size: CGFloat

    var body: some View {
        Image(systemName: page.symbol)
            .font(.system(size: size * 0.56, weight: .medium))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(page.color.gradient, in: .rect(cornerRadius: size * 0.25))
            .accessibilityHidden(true)
    }
}

struct NumberRow: View {
    let title: String
    @Binding var value: Int
    let range: ClosedRange<Int>

    var body: some View {
        LabeledContent(title) {
            HStack(spacing: 6) {
                TextField(title, value: clamped, format: .number)
                    .labelsHidden()
                    .multilineTextAlignment(.trailing)
                    .monospacedDigit()
                    .frame(width: 44)
                Stepper(title, value: clamped, in: range).labelsHidden()
            }
        }
    }

    private var clamped: Binding<Int> {
        Binding { value } set: { value = min(max($0, range.lowerBound), range.upperBound) }
    }
}
