import SwiftUI

struct LabelBreakdown: View {
    private enum Range: String, CaseIterable {
        case week = "Week", month = "Month", all = "All time"
    }

    private static let collapsedCount = 6

    @Environment(AppModel.self) private var model
    @State private var range = Range.all
    @State private var isExpanded = false
    @State private var renamed: String?
    @State private var newName = ""
    @State private var hoveredTask: String?

    var body: some View {
        let totals = model.statistics.values.labelTotals(in: dayKeys)

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Tasks").font(.headline)
                Spacer()
                Picker("Range", selection: $range) {
                    ForEach(Range.allCases, id: \.self) { Text($0.rawValue) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
            }
            ForEach(model.statistics.values.lookalikeLabels(), id: \.self, content: mergeSuggestion)
            if totals.isEmpty {
                Text("No labeled sessions").foregroundStyle(.secondary)
            }
            ForEach(isExpanded ? totals[...] : totals.prefix(Self.collapsedCount), id: \.label) { entry in
                row(entry, longest: totals.first?.minutes ?? 0)
            }
            if totals.count > Self.collapsedCount {
                Button(isExpanded ? "Show Less" : "Show All \(totals.count)") { isExpanded.toggle() }
                    .buttonStyle(QuietButtonStyle(textPadding: 8))
                    .padding(.leading, -8)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .alert("Rename “\(renamed ?? "")”", isPresented: Binding { renamed != nil } set: { if !$0 { renamed = nil } }) {
            TextField("Name", text: $newName)
            Button("Rename") { if let renamed { model.renameLabels([renamed], to: newName) } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Using the name of another task merges the two.")
        }
    }

    private func row(_ entry: LabelStats, longest: Int) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(entry.label).lineLimit(1)
                Spacer()
                Menu { taskActions(entry) } label: {
                    Image(systemName: "ellipsis").frame(width: 22, height: 16).contentShape(.rect)
                }
                .menuStyle(.button)
                .buttonStyle(.plain)
                .menuIndicator(.hidden)
                .fixedSize()
                .opacity(hoveredTask == entry.label ? 1 : 0)
                .accessibilityLabel("Rename or merge")
                Text(entry.minutes.compactDuration).foregroundStyle(.secondary).monospacedDigit()
            }
            GeometryReader { area in
                Capsule()
                    .fill(Color.chartAccent)
                    .frame(width: max(4, area.size.width * Double(entry.minutes) / Double(max(1, longest))))
            }
            .frame(height: 5)
        }
        .contentShape(.rect)
        .hoverHighlight(in: .rect(cornerRadius: 8), color: .white.opacity(0.07), outset: CGSize(width: 8, height: 5))
        .onHover { isHovered in
            if isHovered { hoveredTask = entry.label } else if hoveredTask == entry.label { hoveredTask = nil }
        }
        .help("^[\(entry.count) session](inflect: true)")
        .contextMenu { taskActions(entry) }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func taskActions(_ entry: LabelStats) -> some View {
        Button("Rename…") {
            newName = entry.label
            renamed = entry.label
        }
        Menu("Merge Into") {
            ForEach(model.statistics.values.labelTotals().map(\.label).filter { $0 != entry.label }, id: \.self) { target in
                Button(target) { model.renameLabels([entry.label], to: target) }
            }
        }
    }

    private func mergeSuggestion(_ labels: [String]) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "arrow.triangle.merge").foregroundStyle(.secondary)
            Text("\(labels.map { "“\($0)”" }.formatted(.list(type: .and))) look like the same task")
                .font(.callout)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Menu("Merge") {
                ForEach(labels, id: \.self) { name in
                    Button("Into “\(name)”") { model.renameLabels(Set(labels).subtracting([name]), to: name) }
                }
            }
            .fixedSize()
        }
        .padding(10)
        .background(.primary.opacity(0.05), in: .rect(cornerRadius: 12))
    }

    private var dayKeys: Set<String>? {
        let component: Calendar.Component
        switch range {
        case .week: component = .weekOfYear
        case .month: component = .month
        case .all: return nil
        }
        return Set(Calendar.current.days(in: component, containing: model.today).map { Calendar.current.dayKey(for: $0) })
    }
}
