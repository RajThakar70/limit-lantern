import SwiftUI

struct ThemeTab: View {
    @AppStorage(Theme.schemeKey) private var selected = Theme.Scheme.warm.rawValue

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.l) {
            Text("Theme").font(Theme.Fonts.title)
            HStack(spacing: Theme.Spacing.l) {
                ForEach(Theme.Scheme.allCases) { preview($0) }
            }
            Text("Applies at once to the popover, Dashboard and Settings. The menu bar item stays monochrome.")
                .font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.dim)
            Spacer()
        }
        .padding(Theme.Spacing.xl)
    }

    private func preview(_ scheme: Theme.Scheme) -> some View {
        let palette = scheme.palette
        let isSelected = selected == scheme.rawValue
        return Button { selected = scheme.rawValue } label: {
            VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                ForEach(Array(zip([palette.claude, palette.codex, palette.cursor], [0.72, 0.45, 0.2]).enumerated()),
                        id: \.offset) { _, bar in
                    GeometryReader { geometry in
                        ZStack(alignment: .leading) {
                            Capsule().fill(bar.0.opacity(0.2))
                            Capsule().fill(bar.0).frame(width: geometry.size.width * bar.1)
                        }
                    }
                    .frame(height: 6)
                }
                HStack {
                    Text(scheme.name).font(Theme.Fonts.title)
                    Spacer()
                    if isSelected { Image(systemName: "checkmark") }
                }
                .foregroundStyle(palette.text)
            }
            .padding(Theme.Spacing.l)
            .background(palette.surface, in: .rect(cornerRadius: Theme.Radius.card))
            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.card)
                .stroke(isSelected ? palette.accent : palette.line, lineWidth: 2))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(scheme.name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
