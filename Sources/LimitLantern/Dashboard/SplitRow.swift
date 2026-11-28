import SwiftUI

/// Two views side by side: the first takes `fraction` of the width, both get the same height.
struct SplitRow: Layout {
    var fraction: CGFloat = 0.7
    var spacing = Theme.Spacing.l

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.replacingUnspecifiedDimensions().width
        let height = zip(subviews, widths(width, count: subviews.count))
            .map { view, width in view.sizeThatFits(.init(width: width, height: nil)).height }
            .max() ?? 0
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        for (view, width) in zip(subviews, widths(bounds.width, count: subviews.count)) {
            view.place(at: CGPoint(x: x, y: bounds.minY), proposal: .init(width: width, height: bounds.height))
            x += width + spacing
        }
    }

    /// A single view takes the whole row.
    private func widths(_ total: CGFloat, count: Int) -> [CGFloat] {
        guard count == 2 else { return Array(repeating: total, count: count) }
        let first = ((total - spacing) * fraction).rounded()
        return [first, total - spacing - first]
    }
}
