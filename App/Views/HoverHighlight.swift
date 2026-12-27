import SwiftUI

private struct HoverHighlight<S: InsettableShape>: ViewModifier {
    let shape: S
    let color: Color
    let outset: CGSize
    @Environment(\.isEnabled) private var isEnabled
    @State private var isHovered = false

    func body(content: Content) -> some View {
        content
            .overlay {
                shape.fill(color)
                    .padding(.horizontal, -outset.width)
                    .padding(.vertical, -outset.height)
                    .opacity(isHovered && isEnabled ? 1 : 0)
                    .animation(.easeOut(duration: 0.12), value: isHovered)
                    .allowsHitTesting(false)
            }
            .onHover { isHovered = $0 }
    }
}

extension View {
    /// Shows that an element can be clicked. Goes before `glassEffect`, so that it is drawn on the glass.
    func hoverHighlight(
        in shape: some InsettableShape, color: Color = .white.opacity(0.16), outset: CGSize = .zero
    ) -> some View {
        modifier(HoverHighlight(shape: shape, color: color, outset: outset))
    }
}

/// Text or icon without a background until it is hovered.
struct QuietButtonStyle: ButtonStyle {
    var textPadding: CGFloat = 0

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, textPadding)
            .frame(minWidth: 26, minHeight: 26)
            .contentShape(.capsule)
            .hoverHighlight(in: .capsule)
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}
