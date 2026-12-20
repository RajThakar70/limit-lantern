import Charts
import SwiftUI

enum ChartRange: String, CaseIterable, Identifiable {
    case day = "24 hours", week = "7 days", month = "30 days"
    var id: Self { self }
    var seconds: TimeInterval {
        switch self {
        case .day: 86_400
        case .week: 7 * 86_400
        case .month: 30 * 86_400
        }
    }
}

/// All limits together: history and a dashed projection.
struct LimitsChart: View {
    let id: ProviderID
    let windows: [UsageWindow]
    let samples: [Sample]
    let forecasts: [String: Forecast]
    @State private var range = ChartRange.day
    @State private var hovered: Date?

    private struct Point: Identifiable {
        let time: Date, used: Double, series: String, projected: Bool
        var id: String { "\(series)/\(projected)/\(time.timeIntervalSince1970)" }
    }

    var body: some View {
        let now = Date.now
        let start = now.addingTimeInterval(-range.seconds)
        let recent = samples.filter { $0.time >= start }
        let names = windows.isEmpty ? Array(Set(recent.map(\.window))).sorted() : windows.map(\.name)
        // Samples of a renamed or gone limit are outside the color scale, which crashes Charts.
        let visible = recent.filter { names.contains($0.window) }
        let colors = names.indices.map { Theme.Colors.series($0, startingWith: Theme.Colors.provider(id)) }
        var points = visible.map { Point(time: $0.time, used: $0.used, series: $0.window, projected: false) }
        var end = now
        for window in windows {
            guard let used = window.usedFraction else { continue }
            points.append(Point(time: now, used: used, series: window.name, projected: false))
            guard let forecast = forecasts[window.name], forecast.perHour > 0 else { continue }
            // Project a sixth of the range ahead, stopping at the reset or when full.
            var until = now.addingTimeInterval(range.seconds / 6)
            if let reset = window.resetsAt { until = min(until, reset) }
            until = min(until, now.addingTimeInterval((1 - used) / forecast.perHour * 3600))
            guard until > now else { continue }
            end = max(end, until)
            points.append(Point(time: now, used: used, series: window.name, projected: true))
            points.append(Point(time: until, used: used + forecast.perHour * until.timeIntervalSince(now) / 3600,
                                series: window.name, projected: true))
        }

        return VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            HStack {
                Text("All limits").font(Theme.Fonts.title)
                Spacer()
                Picker("Range", selection: $range) {
                    ForEach(ChartRange.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented).labelsHidden().fixedSize()
            }
            if visible.isEmpty && windows.isEmpty {
                Text("No history yet. It builds up while Limit Lantern is running.")
                    .font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.dim)
            } else {
                Chart {
                    // Four or more soft fills overlap into mud, so those charts get none.
                    ForEach(names.count > 3 ? [] : points.filter { !$0.projected }) { point in
                        AreaMark(x: .value("Time", point.time), y: .value("Used", point.used),
                                 series: .value("Series", "\(point.series)area"), stacking: .unstacked)
                            .foregroundStyle(by: .value("Limit", point.series))
                            .opacity(0.12)
                    }
                    ForEach(points) { point in
                        LineMark(x: .value("Time", point.time), y: .value("Used", point.used),
                                 series: .value("Series", "\(point.series)\(point.projected)"))
                            .foregroundStyle(by: .value("Limit", point.series))
                            .lineStyle(StrokeStyle(lineWidth: 2, dash: point.projected ? [5, 4] : []))
                    }
                    if let hovered {
                        hairLine(at: hovered) {
                            ChartTooltip(title: hovered.formatted(.dateTime.weekday(.abbreviated).hour().minute()),
                                         rows: values(at: hovered, points: points, names: names, colors: colors))
                        }
                    }
                }
                .chartForegroundStyleScale(domain: names, range: colors)
                .chartXScale(domain: start...max(end, now.addingTimeInterval(60)))
                .chartYScale(domain: 0...1)
                .chartYAxis {
                    AxisMarks(values: [0, 0.5, 1]) {
                        AxisGridLine().foregroundStyle(Theme.Colors.line)
                        AxisValueLabel(format: FloatingPointFormatStyle<Double>.Percent())
                    }
                }
                .chartLegend(.hidden)
                .chartHover($hovered)
                .frame(height: 190)
                .padding(.top, Theme.Spacing.l)
                legend(names: names, colors: colors)
            }
        }
    }

    /// Each limit's value at the time under the pointer: recorded, or projected ahead of now.
    private func values(at date: Date, points: [Point], names: [String],
                        colors: [Color]) -> [(color: Color, text: String)] {
        names.indices.compactMap { index in
            let mine = points.filter { $0.series == names[index] }
            var value = mine.last { !$0.projected && $0.time <= date }?.used
            var note = ""
            let ahead = mine.filter(\.projected)
            if date > .now, ahead.count == 2, date <= ahead[1].time {
                let part = date.timeIntervalSince(ahead[0].time) / ahead[1].time.timeIntervalSince(ahead[0].time)
                value = ahead[0].used + (ahead[1].used - ahead[0].used) * part
                note = " projected"
            }
            return value.map {
                (colors[index], "\(names[index]) \($0.formatted(.percent.precision(.fractionLength(0))))\(note)")
            }
        }
    }

    private func legend(names: [String], colors: [Color]) -> some View {
        HStack(spacing: Theme.Spacing.xl) {
            ForEach(names.indices, id: \.self) { index in
                HStack(spacing: Theme.Spacing.s) {
                    colors[index].frame(width: 13, height: 3)
                    Text(names[index])
                }
            }
            Text("Dashed: projected")
        }
        .font(Theme.Fonts.caption)
        .foregroundStyle(Theme.Colors.dim)
    }
}

/// A trend line per product once there are two days of records; a donut until then.
struct ProductSplit: View {
    let current: [Share]
    let shares: [ShareDay]
    @State private var hovered: Date?

    var body: some View {
        let names = current.map(\.name)
        let colors = names.indices.map(Theme.Colors.series)
        let recordedDays = Set(shares.map(\.day)).count

        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            Text("Usage by product").font(Theme.Fonts.title)
            if recordedDays < 2 {
                HStack(spacing: Theme.Spacing.xl) {
                    Chart(current, id: \.name) { share in
                        SectorMark(angle: .value("Share", share.percent), innerRadius: .ratio(0.65), angularInset: 1)
                            .foregroundStyle(by: .value("Product", share.name))
                    }
                    .chartForegroundStyleScale(domain: names, range: colors)
                    .chartLegend(.hidden)
                    .frame(width: 130, height: 130)
                    legend
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                note("The trend appears from the second day recorded.")
            } else {
                Chart {
                    ForEach(shares.filter { names.contains($0.name) }, id: \.chartID) { share in
                        LineMark(x: .value("Day", share.day, unit: .day), y: .value("Share", share.percent / 100))
                            .foregroundStyle(by: .value("Product", share.name))
                        PointMark(x: .value("Day", share.day, unit: .day), y: .value("Share", share.percent / 100))
                            .foregroundStyle(by: .value("Product", share.name))
                    }
                    if let day = hovered.map(Calendar.current.startOfDay(for:)),
                       shares.contains(where: { $0.day == day }) {
                        hairLine(at: day.addingTimeInterval(43_200)) {
                            ChartTooltip(title: shortDay(day), rows: names.indices.compactMap { index in
                                shares.first { $0.day == day && $0.name == names[index] }
                                    .map { (colors[index], "\($0.name) \(Int($0.percent))%") }
                            })
                        }
                    }
                }
                .chartHover($hovered)
                .chartForegroundStyleScale(domain: names, range: colors)
                .chartLegend(.hidden)
                .chartYScale(domain: 0...1)
                .chartYAxis {
                    AxisMarks(values: [0, 0.5, 1]) {
                        AxisGridLine().foregroundStyle(Theme.Colors.line)
                        AxisValueLabel(format: FloatingPointFormatStyle<Double>.Percent())
                    }
                }
                .frame(height: 130)
                legend
                note("Each point is the 7-day split reported that day, not that day alone.")
            }
        }
    }

    private var legend: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) { legendRows }
    }

    private var legendRows: some View {
        ForEach(current.indices, id: \.self) { index in
            HStack(spacing: Theme.Spacing.s) {
                Circle().fill(Theme.Colors.series(index)).frame(width: 8, height: 8)
                Text("\(current[index].name) \(Int(current[index].percent))%").font(Theme.Fonts.body)
            }
        }
    }

    private func note(_ text: String) -> some View {
        Text(text).font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.dim)
    }
}

private extension ShareDay {
    var chartID: String { "\(name)/\(day.timeIntervalSince1970)" }
}

struct ModelUse: View {
    let days: [DailyUse]
    @State private var hovered: Date?

    var body: some View {
        let used = days.filter { $0.value > 0 }      // models with no use stay off the legend
        let models = Array(Set(used.map(\.model))).sorted()
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            Text("Daily use by model").font(Theme.Fonts.title)
            Text("Last 30 days, % of the day's use").font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.dim)
            Chart {
                ForEach(used.indices, id: \.self) { index in
                    LineMark(x: .value("Day", used[index].day, unit: .day), y: .value("Percent", used[index].value),
                             series: .value("Model", used[index].model))
                        .foregroundStyle(by: .value("Model", used[index].model))
                    PointMark(x: .value("Day", used[index].day, unit: .day), y: .value("Percent", used[index].value))
                        .foregroundStyle(by: .value("Model", used[index].model))
                        .symbolSize(20)
                }
                if let day = hovered.map(Calendar.current.startOfDay(for:)) {
                    let onDay = used.filter { Calendar.current.startOfDay(for: $0.day) == day }
                    if !onDay.isEmpty {
                        hairLine(at: day.addingTimeInterval(43_200)) {
                            ChartTooltip(title: shortDay(day), rows: onDay.map { use in
                                (Theme.Colors.series(models.firstIndex(of: use.model) ?? 0),
                                 "\(use.model) \(Int(use.value))%")
                            })
                        }
                    }
                }
            }
            .chartHover($hovered)
            .chartForegroundStyleScale(domain: models, range: models.indices.map(Theme.Colors.series))
            // The whole month, so a few days of use don't stretch to fill it.
            .chartXScale(domain: Date.now.addingTimeInterval(-30 * 86_400)...Date.now.addingTimeInterval(4 * 86_400))   // room for the last date label
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: 10)) {
                    AxisGridLine().foregroundStyle(Theme.Colors.line)
                    AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                }
            }
            .frame(height: 170)
            Text("Percentages as the provider reports them.")
                .font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.dim)
        }
    }
}

/// Tokens per day and model, from logs on this Mac.
struct TokenUsageChart: View {
    let records: [TokenRecord]
    @State private var hovered: Date?
    @State private var showCost = false

    private struct Bar: Identifiable {
        let day: Date, model: String, value: Double     // tokens, or USD at API prices
        var id: String { "\(model)/\(day.timeIntervalSince1970)" }
    }

    var body: some View {
        let calendar = Calendar.current
        let groups = Dictionary(grouping: records) { (record: TokenRecord) -> String in
            let day: Date = calendar.startOfDay(for: record.time)
            return "\(day.timeIntervalSince1970)|\(record.model)"
        }
        let bars: [Bar] = groups.values.map { (group: [TokenRecord]) -> Bar in
            let costs: [Double] = group.compactMap(Pricing.cost)
            let tokens: Int = group.reduce(0) { $0 + $1.input + $1.output }
            return Bar(day: calendar.startOfDay(for: group[0].time), model: group[0].model,
                       value: showCost ? costs.reduce(0, +) : Double(tokens))
        }
        let models = Array(Set(records.map(\.model))).sorted()
        let colors = models.indices.map(Theme.Colors.series)

        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            HStack {
                Text("Tokens on this Mac").font(Theme.Fonts.title)
                Spacer()
                Picker("Show", selection: $showCost) {
                    Text("Tokens").tag(false)
                    Text("Cost").tag(true)
                }
                .pickerStyle(.segmented).labelsHidden().fixedSize()
            }
            Text(showCost ? "Last 30 days: \(money(records.compactMap(Pricing.cost).reduce(0, +))) at API prices"
                          : "Last 30 days: \(total(\.input)) in, \(total(\.output)) out, \(total(\.cached)) from cache")
                .font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.dim)
            Chart {
                ForEach(bars) { bar in
                    BarMark(x: .value("Day", bar.day, unit: .day), y: .value(showCost ? "Cost" : "Tokens", bar.value))
                        .foregroundStyle(by: .value("Model", bar.model))
                }
                if let day = hovered.map(calendar.startOfDay(for:)) {
                    let shown = bars.filter { $0.day == day }.sorted { $0.model < $1.model }
                    if !shown.isEmpty {
                        hairLine(at: day.addingTimeInterval(43_200)) {
                            ChartTooltip(title: shortDay(day), rows: shown.map { bar in
                                (Theme.Colors.series(models.firstIndex(of: bar.model) ?? 0),
                                 "\(bar.model) \(label(bar.value))")
                            })
                        }
                    }
                }
            }
            .chartForegroundStyleScale(domain: models, range: colors)
            .chartXScale(domain: Date.now.addingTimeInterval(-30 * 86_400)...Date.now.addingTimeInterval(86_400))
            .chartYAxis {
                AxisMarks {
                    AxisGridLine().foregroundStyle(Theme.Colors.line)
                    if showCost {
                        AxisValueLabel(format: FloatingPointFormatStyle<Double>.Currency(code: "USD")
                            .precision(.fractionLength((bars.map(\.value).max() ?? 0) < 10 ? 2 : 0)))
                    } else {
                        AxisValueLabel(format: FloatingPointFormatStyle<Double>().notation(.compactName))
                    }
                }
            }
            .chartHover($hovered)
            .frame(height: 160)
            Text(showCost ? "Estimated at API prices, cache reads included; models without a listed price count as $0."
                          : "Input and output, not cache. Only sessions run on this Mac.")
                .font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.dim)
        }
    }

    private func total(_ count: KeyPath<TokenRecord, Int>) -> String {
        compact(records.reduce(0) { $0 + $1[keyPath: count] })
    }

    private func compact(_ value: Int) -> String { value.formatted(.number.notation(.compactName)) }

    private func money(_ value: Double) -> String { value.formatted(.currency(code: "USD").precision(.fractionLength(value < 10 ? 2 : 0))) }

    private func label(_ value: Double) -> String { showCost ? money(value) : compact(Int(value)) }
}
