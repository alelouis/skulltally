import SkullTallyCore
import SwiftUI
import WidgetKit

/// "Who's winning": the latest game's standings, on the home screen and the lock screen.
/// The app writes a `LeaderboardSnapshot` and reloads the timeline after every change,
/// so the widget never needs to refresh on its own.
@main
struct SkullTallyWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Leaderboard", provider: Provider()) { entry in
            LeaderboardView(snapshot: entry.snapshot)
        }
        .configurationDisplayName("Qui gagne ?")
        .description("Le classement de la partie en cours.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
    }
}

struct Entry: TimelineEntry {
    let date: Date
    let snapshot: LeaderboardSnapshot?
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry {
        Entry(date: .now, snapshot: .preview)
    }

    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        // the widget gallery shows a sample game when there's no real one yet
        let snapshot = LeaderboardSnapshot.load() ?? (context.isPreview ? .preview : nil)
        completion(Entry(date: .now, snapshot: snapshot))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        completion(Timeline(entries: [Entry(date: .now, snapshot: LeaderboardSnapshot.load())], policy: .never))
    }
}

// MARK: - Views

private struct LeaderboardView: View {
    let snapshot: LeaderboardSnapshot?

    @Environment(\.widgetFamily) private var family

    var body: some View {
        Group {
            if let snapshot {
                switch family {
                case .accessoryInline: InlineView(snapshot: snapshot)
                case .accessoryRectangular: RectangularView(snapshot: snapshot)
                case .systemMedium: MediumView(snapshot: snapshot)
                default: SmallView(snapshot: snapshot)
                }
            } else {
                EmptyStateView(compact: family != .systemSmall && family != .systemMedium)
            }
        }
        .containerBackground(for: .widget) { Leather() }
    }
}

/// The brown leather of the app icon.
private struct Leather: View {
    var body: some View {
        RadialGradient(colors: [Color(red: 0.45, green: 0.32, blue: 0.13), Color(red: 0.27, green: 0.08, blue: 0.02)],
                       center: .top, startRadius: 10, endRadius: 260)
    }
}

private extension Color {
    static let gold = Color(red: 0.98, green: 0.80, blue: 0.32)
    static let parchment = Color(red: 0.98, green: 0.94, blue: 0.85)
}

private extension LeaderboardSnapshot {
    var progress: String {
        if isFinished { return "Partie terminée" }
        if roundsPlayed == 0 { return "Manche 1 à jouer" }
        // rounds played, not the round being played
        return "\(roundsPlayed) / \(Game.roundCount) manches"
    }

    var leaderNames: String {
        leaders.map(\.name).formatted(.list(type: .and))
    }

    static let preview = LeaderboardSnapshot(
        roundsPlayed: 6, isFinished: false,
        rows: [.init(rank: 1, name: "Cléo", total: 180, seat: 2),
               .init(rank: 2, name: "Léon", total: 150, seat: 3),
               .init(rank: 3, name: "Anne", total: 90, seat: 0),
               .init(rank: 4, name: "Bart", total: -20, seat: 1)],
        updatedAt: .now)
}

private struct SmallView: View {
    let snapshot: LeaderboardSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(snapshot.progress)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.parchment.opacity(0.75))
            Spacer(minLength: 0)
            if snapshot.leaders.isEmpty {
                Text(snapshot.rows.map(\.name).formatted(.list(type: .and)))
                    .font(.headline)
                    .foregroundStyle(Color.parchment)
                    .lineLimit(3)
            } else {
                Image(systemName: "crown.fill")
                    .font(.title3)
                    .foregroundStyle(Color.gold)
                Text(snapshot.leaderNames)
                    .font(.title2.bold())
                    .foregroundStyle(Color.gold)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                Text(snapshot.leaders.count > 1 ? "\(snapshot.leaders[0].total) · ex æquo" : "\(snapshot.leaders[0].total) points")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(Color.parchment)
                if let next = snapshot.rows.first(where: { $0.rank > 1 }) {
                    Text("\(next.rank). \(next.name) \(next.total)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(Color.parchment.opacity(0.75))
                        .lineLimit(1)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct MediumView: View {
    let snapshot: LeaderboardSnapshot

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            SmallView(snapshot: snapshot)
                .frame(maxWidth: 130)
            VStack(alignment: .leading, spacing: 5) {
                ForEach(snapshot.rows.prefix(6), id: \.seat) { row in
                    HStack(spacing: 6) {
                        Text("\(row.rank)")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(Color.parchment.opacity(0.6))
                            .frame(width: 14, alignment: .trailing)
                        Circle()
                            .fill(Color.seat(row.seat))
                            .frame(width: 8, height: 8)
                        Text(row.name)
                            .font(.subheadline)
                            .lineLimit(1)
                        Spacer(minLength: 4)
                        Text("\(row.total)")
                            .font(.subheadline.bold().monospacedDigit())
                    }
                    .foregroundStyle(row.rank == 1 && snapshot.roundsPlayed > 0 ? Color.gold : Color.parchment)
                }
                if snapshot.rows.count > 6 {
                    Text("et \(snapshot.rows.count - 6) autre\(snapshot.rows.count > 7 ? "s" : "")")
                        .font(.caption)
                        .foregroundStyle(Color.parchment.opacity(0.6))
                }
            }
        }
    }
}

private struct RectangularView: View {
    let snapshot: LeaderboardSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(snapshot.progress)
                .font(.caption2)
                .widgetAccentable()
            ForEach(snapshot.rows.prefix(2), id: \.seat) { row in
                HStack {
                    Text("\(row.rank == 1 ? "👑 " : "")\(row.name)").lineLimit(1)
                    Spacer()
                    Text("\(row.total)").monospacedDigit()
                }
                .font(.headline)
            }
        }
    }
}

private struct InlineView: View {
    let snapshot: LeaderboardSnapshot

    var body: some View {
        if let leader = snapshot.leaders.first {
            Text("👑 \(snapshot.leaderNames) \(leader.total) · \(snapshot.isFinished ? "fin" : "M\(snapshot.roundsPlayed)")")
        } else {
            Text("Skull Tally · \(snapshot.progress)")
        }
    }
}

private struct EmptyStateView: View {
    let compact: Bool

    var body: some View {
        if compact {
            Text("Aucune partie en cours")
        } else {
            VStack(spacing: 6) {
                Image(systemName: "crown")
                    .font(.title)
                    .foregroundStyle(Color.gold)
                Text("Aucune partie en cours")
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Color.parchment)
            }
        }
    }
}

#Preview(as: .systemSmall) {
    SkullTallyWidget()
} timeline: {
    Entry(date: .now, snapshot: .preview)
    Entry(date: .now, snapshot: nil)
}

#Preview(as: .systemMedium) {
    SkullTallyWidget()
} timeline: {
    Entry(date: .now, snapshot: .preview)
}
