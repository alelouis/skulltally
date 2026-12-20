import SwiftUI

/// Round − / + button, big enough to hit with the phone lying on the table.
struct StepButton: View {
    let systemImage: String
    let label: LocalizedStringKey
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.title2.bold())
                .frame(width: 52, height: 52)
        }
        .buttonStyle(.bordered)
        .buttonBorderShape(.circle)
        .accessibilityLabel(label)
    }
}

/// A − value + control.
struct Stepper52: View {
    @Binding var value: Int
    let range: ClosedRange<Int>
    let accessibilityName: String

    var body: some View {
        HStack(spacing: 12) {
            StepButton(systemImage: "minus", label: "Moins") { value -= 1 }
                .disabled(value <= range.lowerBound)
            Text("\(value)")
                .font(.largeTitle.bold().monospacedDigit())
                .frame(minWidth: 44)
                .contentTransition(.numericText(value: Double(value)))
                .accessibilityLabel("\(accessibilityName) : \(value)")
            StepButton(systemImage: "plus", label: "Plus") { value += 1 }
                .disabled(value >= range.upperBound)
        }
        .animation(.snappy, value: value)
        .sensoryFeedback(.selection, trigger: value)
    }
}

/// A capsule that is tapped to cycle through its values; filled while its value isn't zero.
struct CycleChip: View {
    let label: String
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .foregroundStyle(isOn ? Color.white : Color.primary)
                .background(isOn ? Color.accentColor : Color(.tertiarySystemFill), in: .capsule)
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: label)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// Points with their sign, green when positive, red when negative.
struct PointsText: View {
    let points: Int

    var body: some View {
        Text(points, format: .number.sign(strategy: .always(includingZero: false)))
            .monospacedDigit()
            .foregroundStyle(points > 0 ? Color.green : points < 0 ? Color.red : Color.secondary)
    }
}

/// Lays its children out left to right, wrapping onto new lines.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        let frames = arrange(subviews, width: width)
        let height = frames.map(\.maxY).max() ?? 0
        let usedWidth = frames.map(\.maxX).max() ?? 0
        return CGSize(width: proposal.width ?? usedWidth, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (subview, frame) in zip(subviews, arrange(subviews, width: bounds.width)) {
            subview.place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                          proposal: ProposedViewSize(frame.size))
        }
    }

    private func arrange(_ subviews: Subviews, width: CGFloat) -> [CGRect] {
        var frames: [CGRect] = []
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            frames.append(CGRect(origin: CGPoint(x: x, y: y), size: size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return frames
    }
}
