import Charts
import SwiftUI

extension View {
    /// Reports the date under the pointer. (`chartXSelection` on macOS needs a click.)
    func chartHover(_ date: Binding<Date?>) -> some View {
        chartOverlay { proxy in
            GeometryReader { geometry in
                Color.clear.contentShape(.rect).onContinuousHover { phase in
                    guard case .active(let point) = phase, let frame = proxy.plotFrame else {
                        date.wrappedValue = nil
                        return
                    }
                    date.wrappedValue = proxy.value(atX: point.x - geometry[frame].origin.x)
                }
            }
        }
    }
}

/// The popup beside the pointer: a heading and one colored line per value.
struct ChartTooltip: View {
    let title: String
    let rows: [(color: Color, text: String)]

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).foregroundStyle(Theme.Colors.dim)
            ForEach(rows.indices, id: \.self) { index in
                HStack(spacing: Theme.Spacing.s) {
                    Circle().fill(rows[index].color).frame(width: 7, height: 7)
                    Text(rows[index].text)
                }
            }
        }
        .font(Theme.Fonts.caption)
        .padding(Theme.Spacing.m)
        .background(Theme.Colors.raised, in: .rect(cornerRadius: 6))
        .fixedSize()
    }
}

/// A vertical hair line at `date` carrying the popup, kept inside the chart.
func hairLine(at date: Date, @ViewBuilder popup: @escaping () -> some View) -> some ChartContent {
    RuleMark(x: .value("Time", date))
        .foregroundStyle(Theme.Colors.dim)
        .annotation(position: .top, spacing: 0,
                    overflowResolution: .init(x: .fit(to: .chart), y: .fit(to: .chart)), content: popup)
}
