import SwiftUI

// Shared by the app and the widget, so a player has the same color in both.
extension Color {
    /// One color per seat, distinct from each other, readable on light and dark backgrounds.
    static func seat(_ index: Int) -> Color {
        let colors: [Color] = [.blue, .orange, .green, .pink, .purple, .teal, .brown, .indigo]
        return colors[index % colors.count]
    }
}
