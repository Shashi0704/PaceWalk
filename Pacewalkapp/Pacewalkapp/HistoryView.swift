import SwiftUI
import SwiftData

struct HistoryView: View {
    @Query(sort: \WalkSession.date, order: .reverse) private var sessions: [WalkSession]
    @Query private var profiles: [UserProfile]
    @Environment(\.modelContext) private var context

    var profile: UserProfile? { profiles.first }
    @State private var filterType = "all"

    var filtered: [WalkSession] {
        filterType == "all" ? sessions : sessions.filter { $0.sessionType == filterType }
    }

    var weekSessions: [WalkSession] {
        let start = Calendar.current.date(byAdding: .day, value: -7, to: .now)!
        return sessions.filter { $0.date >= start }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if !weekSessions.isEmpty { weeklySummary }

                    // Filter pills
                    HStack(spacing: 8) {
                        filterChip("All", tag: "all")
                        filterChip("Planned", tag: "planned")
                        filterChip("Tracked", tag: "tracked")
                        Spacer()
                    }

                    if filtered.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "clock.badge.xmark").font(.system(size: 48)).foregroundStyle(Color.textSub)
                            Text("No sessions yet").font(.system(.headline, design: .rounded)).foregroundStyle(Color.textSub)
                        }.padding(40)
                    } else {
                        LazyVStack(spacing: 12) {
                            ForEach(filtered) { session in
                                SessionCard(session: session, useMetric: profile?.useMetric ?? true)
                                    .contextMenu {
                                        Button(role: .destructive) { context.delete(session) } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                            }
                        }
                    }
                    Spacer(minLength: 40)
                }
                .padding(.horizontal).padding(.top, 12)
            }
            .background(Color.black)
            .navigationTitle("History")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    var weeklySummary: some View {
        let steps = weekSessions.reduce(0) { $0 + $1.steps }
        let cal   = weekSessions.reduce(0.0) { $0 + $1.caloriesBurned }
        let dist  = weekSessions.reduce(0.0) { $0 + $1.distanceMeters }
        return HStack(spacing: 12) {
            weekStat(label: "Steps",    value: "\(steps.formatted())",   icon: "figure.walk", color: .brand)
            weekStat(label: "Calories", value: "\(Int(cal))",             icon: "flame.fill",  color: .orange)
            weekStat(label: "Distance", value: WalkCalculator.formatDistance(dist, metric: profile?.useMetric ?? true),
                     icon: "arrow.left.arrow.right", color: .blue)
        }
        .padding(16).background(Color.card).clipShape(RoundedRectangle(cornerRadius: 18))
    }

    func weekStat(label: String, value: String, icon: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon).foregroundStyle(color).font(.subheadline)
            Text(value).font(.system(.caption, design: .rounded, weight: .bold)).foregroundStyle(.white)
                .lineLimit(1).minimumScaleFactor(0.6)
            Text(label).font(.caption2).foregroundStyle(Color.textSub)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 10)
        .background(Color.surface).clipShape(RoundedRectangle(cornerRadius: 12))
    }

    func filterChip(_ label: String, tag: String) -> some View {
        Button { filterType = tag } label: {
            Text(label)
                .font(.system(.caption, design: .rounded, weight: .semibold))
                .foregroundStyle(filterType == tag ? .black : .white)
                .padding(.vertical, 7).padding(.horizontal, 14)
                .background(filterType == tag ? Color.brand : Color.card)
                .clipShape(Capsule())
        }
    }
}

struct SessionCard: View {
    let session: WalkSession
    let useMetric: Bool

    var typeColor: Color { session.sessionType == "planned" ? .blue : .brand }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(session.sessionType == "planned" ? "Planned" : "Tracked",
                      systemImage: session.sessionType == "planned" ? "map.fill" : "figure.walk.motion")
                    .font(.caption).foregroundStyle(typeColor)
                    .padding(.vertical, 4).padding(.horizontal, 10)
                    .background(typeColor.opacity(0.15)).clipShape(Capsule())
                Spacer()
                Text(session.date, format: .dateTime.month(.abbreviated).day().hour().minute())
                    .font(.caption).foregroundStyle(Color.textSub)
            }

            if !session.fromLocationName.isEmpty || !session.toLocationName.isEmpty {
                HStack(spacing: 6) {
                    Text(session.fromLocationName.isEmpty ? "Start" : session.fromLocationName)
                    Image(systemName: "arrow.right").font(.caption2)
                    Text(session.toLocationName.isEmpty ? "End" : session.toLocationName)
                }.font(.caption).foregroundStyle(Color.textSub)
            }

            HStack(spacing: 0) {
                statCell(value: "\(session.steps.formatted())", label: "steps")
                Divider().frame(height: 30)
                statCell(value: WalkCalculator.formatDistance(session.distanceMeters, metric: useMetric), label: "dist")
                Divider().frame(height: 30)
                statCell(value: WalkCalculator.formatDuration(session.durationSeconds), label: "time")
                Divider().frame(height: 30)
                statCell(value: "\(Int(session.caloriesBurned))", label: "kcal")
            }
        }
        .padding(14).background(Color.card).clipShape(RoundedRectangle(cornerRadius: 16))
    }

    func statCell(value: String, label: String) -> some View {
        VStack(spacing: 3) {
            Text(value).font(.system(.caption, design: .rounded, weight: .bold)).foregroundStyle(.white)
                .lineLimit(1).minimumScaleFactor(0.6)
            Text(label).font(.caption2).foregroundStyle(Color.textSub)
        }.frame(maxWidth: .infinity)
    }
}
