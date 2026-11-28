import Charts
import SwiftUI

struct StatsView: View {
    let stats: StatsStore
    @State private var confirmingReset = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: Theme.Spacing.md) {
                        StatTile(title: "Best", value: stats.best.map { TimeFormat.short($0.seconds) })
                        StatTile(title: "Last 5 average", value: stats.recentAverage(5).map(TimeFormat.short))
                        StatTile(title: "Average", value: stats.overallAverage.map(TimeFormat.short))
                        StatTile(title: "Clean solves", value: stats.clean.isEmpty ? nil : stats.clean.count.formatted())
                    }
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }

                if stats.clean.count >= 2 {
                    Section {
                        TrendChart(records: Array(stats.clean.suffix(30)))
                            .frame(height: 200)
                            .padding(.vertical, Theme.Spacing.sm)
                    } header: {
                        Text("Solve time, last \(min(30, stats.clean.count)) clean solves")
                    } footer: {
                        Text("Clean solves used no hints, coach or reveal. Touch the chart to read a solve.")
                    }
                }

                Section("History") {
                    if stats.history.isEmpty {
                        Text("Solve a roll on Practice and it shows up here.")
                            .foregroundStyle(Theme.Colors.textSecondary)
                    }
                    ForEach(stats.history) { record in
                        HistoryRow(record: record, isBest: record.id == stats.best?.id)
                    }
                }

                if !stats.records.isEmpty {
                    Section {
                        Button("Clear history", role: .destructive) { confirmingReset = true }
                    }
                }
            }
            .navigationTitle("Stats")
            .confirmationDialog("Clear all solve history?", isPresented: $confirmingReset, titleVisibility: .visible) {
                Button("Clear history", role: .destructive) { stats.removeAll() }
            } message: {
                Text("This can't be undone.")
            }
        }
    }
}

private struct StatTile: View {
    let title: String
    let value: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).captionSecondary()
            Text(value ?? "—")
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(value == nil ? Theme.Colors.textTertiary : Theme.Colors.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// One series, so no legend: the section header names it.
private struct TrendChart: View {
    let records: [SolveRecord]
    @State private var selectedIndex: Int?

    var body: some View {
        let points = Array(records.enumerated())
        Chart {
            ForEach(points, id: \.element.id) { index, record in
                LineMark(x: .value("Solve", index + 1), y: .value("Seconds", record.seconds))
                    .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                    .interpolationMethod(.monotone)
                PointMark(x: .value("Solve", index + 1), y: .value("Seconds", record.seconds))
                    .symbolSize(64)
            }
            .foregroundStyle(Theme.Colors.accent)

            if let selectedIndex, records.indices.contains(selectedIndex - 1) {
                let record = records[selectedIndex - 1]
                RuleMark(x: .value("Solve", selectedIndex))
                    .foregroundStyle(Theme.Colors.separator)
                    .lineStyle(StrokeStyle(lineWidth: 1))
                    .annotation(position: .top, overflowResolution: .init(x: .fit(to: .chart), y: .disabled)) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(TimeFormat.short(record.seconds)).font(.caption.weight(.bold)).monospacedDigit()
                            Text("#\(record.puzzleNumber.formatted()) · \(record.difficulty.name)")
                            Text(record.date, format: .dateTime.day().month().hour().minute())
                        }
                        .font(.caption2)
                        .foregroundStyle(Theme.Colors.textPrimary)
                        .padding(6)
                        .background(Theme.Colors.surfaceElevated, in: RoundedRectangle(cornerRadius: 6))
                        .shadow(color: .black.opacity(0.12), radius: 3, y: 1)
                    }
            }
        }
        .chartXSelection(value: $selectedIndex)
        .chartXAxis(.hidden)
        .chartYAxis {
            AxisMarks(position: .leading) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                    .foregroundStyle(Theme.Colors.separator.opacity(0.6))
                AxisValueLabel {
                    if let seconds = value.as(Double.self) {
                        Text(TimeFormat.axis(seconds))
                    }
                }
                .foregroundStyle(Theme.Colors.textSecondary)
            }
        }
        .accessibilityLabel("Solve times")
        .accessibilityValue(records.map { TimeFormat.short($0.seconds) }.joined(separator: ", "))
    }
}

private struct HistoryRow: View {
    let record: SolveRecord
    let isBest: Bool

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(TimeFormat.short(record.seconds))
                        .font(.body.weight(.semibold))
                        .monospacedDigit()
                    if isBest {
                        Label("Best", systemImage: "trophy.fill")
                            .font(.caption.weight(.semibold))
                            .labelStyle(.titleAndIcon)
                            .foregroundStyle(Theme.Colors.textSecondary)
                    }
                }
                Text("#\(record.puzzleNumber.formatted()) · \(record.difficulty.name)")
                    .captionSecondary()
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(record.date, format: .relative(presentation: .named))
                    .captionSecondary()
                if record.assisted {
                    Text("Assisted").font(.caption2.weight(.medium)).foregroundStyle(Theme.Colors.textTertiary)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}
