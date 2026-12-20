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

/// A − value + control. For VoiceOver it's a single adjustable element: swipe up or down.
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
            StepButton(systemImage: "plus", label: "Plus") { value += 1 }
                .disabled(value >= range.upperBound)
        }
        .animation(.snappy, value: value)
        .sensoryFeedback(.selection, trigger: value)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityName)
        .accessibilityValue("\(value)")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: if value < range.upperBound { value += 1 }
            case .decrement: if value > range.lowerBound { value -= 1 }
            @unknown default: break
            }
        }
    }
}

/// A pill that is tapped to cycle through its values; filled while its value isn't zero.
/// At least 44 pt high (the minimum touch target); long labels wrap instead of overflowing.
struct CycleChip: View {
    let label: String
    let isOn: Bool
    var hint: String? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.subheadline.weight(.medium))
                .multilineTextAlignment(.leading)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .frame(minHeight: 44)
                .foregroundStyle(isOn ? Color.white : Color.primary)
                .background(isOn ? Color.accentColor : Color(.tertiarySystemFill),
                            in: .rect(cornerRadius: 22, style: .continuous))
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: label)
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityHint(hint ?? "")
    }
}

/// The confirm button pinned at the bottom of a long form, with a status line above it.
struct ConfirmBar<Status: View>: View {
    let title: LocalizedStringKey
    let isEnabled: Bool
    let action: () -> Void
    @ViewBuilder let status: Status

    var body: some View {
        VStack(spacing: 10) {
            status
                .multilineTextAlignment(.center)
            Button(action: action) {
                Text(title)
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(!isEnabled)
        }
        .padding(.horizontal)
        .padding(.top, 10)
        .padding(.bottom, 6)
        .frame(maxWidth: .infinity)
        .background(.bar)
    }
}

/// Points with their sign (a real minus, −10), green when positive, red when negative.
struct PointsText: View {
    let points: Int

    var body: some View {
        Text(points > 0 ? "+\(points)" : points < 0 ? "\u{2212}\(-points)" : "0")
            .monospacedDigit()
            .foregroundStyle(points > 0 ? Color.gain : points < 0 ? Color.loss : Color.secondary)
            .accessibilityLabel("\(points) points")
    }
}

extension Color {
    /// Green for points won: darker than the system green on light backgrounds, where
    /// the system green is too pale for text; the system green on dark ones.
    static let gain = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? .systemGreen
            : UIColor(red: 0.11, green: 0.52, blue: 0.20, alpha: 1)
    })

    /// Red for points lost, slightly darker than the system red on light backgrounds.
    static let loss = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? .systemRed
            : UIColor(red: 0.80, green: 0.13, blue: 0.13, alpha: 1)
    })
}

/// Lays its children out left to right, wrapping onto new lines.
/// A child wider than the line is given the line's width, so its text wraps.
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
            var size = subview.sizeThatFits(.unspecified)
            if size.width > width {
                size = subview.sizeThatFits(ProposedViewSize(width: width, height: nil))
                size.width = min(size.width, width)
            }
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
