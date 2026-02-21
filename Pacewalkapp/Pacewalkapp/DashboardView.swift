import SwiftUI
import SwiftData

struct DashboardView: View {
    @ObservedObject var tracker: StepTrackerViewModel
    @ObservedObject var healthKit: HealthKitManager
    @Query private var profiles: [UserProfile]
    @Query(sort: \WalkSession.date, order: .reverse) private var sessions: [WalkSession]

    var profile: UserProfile? { profiles.first }

    // Use CoreMotion steps, fall back to HealthKit
    var displaySteps: Int    { tracker.todaySteps > 0 ? tracker.todaySteps : healthKit.healthStepsToday }
    var displayCal: Double   { tracker.todayCalories > 0 ? tracker.todayCalories : healthKit.healthCaloriesToday }
    var displayDist: Double  { tracker.todayDistance > 0 ? tracker.todayDistance : healthKit.healthDistanceToday }

    var stepProgress: Double {
        guard let p = profile, p.dailyStepGoal > 0 else { return 0 }
        return Double(displaySteps) / Double(p.dailyStepGoal)
    }

    var weeklySteps: Int {
        let start = Calendar.current.date(byAdding: .day, value: -6, to: .now)!
        return sessions.filter { $0.date >= start }.reduce(0) { $0 + $1.steps }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {

                    // Greeting
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(greeting)
                                .font(.system(.subheadline, design: .rounded))
                                .foregroundStyle(Color.textSub)
                            Text(profile?.name ?? "Athlete")
                                .font(.system(.title2, design: .rounded, weight: .bold))
                                .foregroundStyle(.white)
                        }
                        Spacer()
                        // HealthKit badge
                        if healthKit.isAuthorized {
                            Label("Health Synced", systemImage: "heart.fill")
                                .font(.caption2)
                                .foregroundStyle(.pink)
                                .padding(.vertical, 5)
                                .padding(.horizontal, 10)
                                .background(Color.pink.opacity(0.12))
                                .clipShape(Capsule())
                        }
                    }
                    .padding(.horizontal)

                    // Hero ring
                    heroSection

                    // Stats grid
                    LazyVGrid(columns: [.init(), .init()], spacing: 12) {
                        StatCard(
                            title: "Distance",
                            value: WalkCalculator.formatDistance(displayDist, metric: profile?.useMetric ?? true),
                            unit: "today", icon: "arrow.left.arrow.right"
                        )
                        StatCard(
                            title: "Calories",
                            value: String(format: "%.0f", displayCal),
                            unit: "kcal burned", icon: "flame.fill", color: .orange
                        )
                        StatCard(
                            title: "This Week",
                            value: "\(weeklySteps.formatted())",
                            unit: "steps (7 days)", icon: "calendar", color: .purple
                        )
                        StatCard(
                            title: "Goal",
                            value: "\(profile?.dailyStepGoal ?? 8000)",
                            unit: "daily target", icon: "target", color: .yellow
                        )
                    }
                    .padding(.horizontal)

                    // HealthKit source info
                    if healthKit.isAuthorized && tracker.todaySteps == 0 {
                        Label("Step data sourced from Apple Health", systemImage: "info.circle")
                            .font(.caption2)
                            .foregroundStyle(Color.textSub)
                    }

                    motivationBanner.padding(.horizontal)

                    Spacer(minLength: 40)
                }
                .padding(.top, 8)
            }
            .background(Color.black)
            .navigationTitle("Today")
            .navigationBarTitleDisplayMode(.large)
            .refreshable { Task { await healthKit.fetchTodayStats() } }
        }
    }

    var greeting: String {
        let h = Calendar.current.component(.hour, from: .now)
        switch h {
        case 5..<12:  return "Good morning,"
        case 12..<17: return "Good afternoon,"
        case 17..<21: return "Good evening,"
        default:      return "Good night,"
        }
    }

    var heroSection: some View {
        ZStack {
            Circle().fill(Color.brand.opacity(0.05)).frame(width: 220, height: 220)
            RingView(progress: stepProgress, size: 200, lineWidth: 18)
            VStack(spacing: 4) {
                Text("\(displaySteps)")
                    .font(.system(size: 48, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                Text("steps today")
                    .font(.subheadline)
                    .foregroundStyle(Color.textSub)
                if stepProgress >= 1 {
                    Text("🎉 Goal reached!")
                        .font(.caption).foregroundStyle(Color.brand)
                } else {
                    Text("\(max(0, (profile?.dailyStepGoal ?? 8000) - displaySteps)) to go")
                        .font(.caption).foregroundStyle(Color.textSub)
                }
            }
        }
        .padding(.vertical, 20)
    }

    var motivationBanner: some View {
        let msgs: [(Double, String)] = [
            (0,    "Start walking – every step counts! 💪"),
            (0.25, "Great start! Keep the momentum 🚶"),
            (0.5,  "Halfway there! You're doing amazing 🔥"),
            (0.75, "Almost there! Push through 🏃"),
            (1.0,  "Goal crushed! Incredible work today 🏆")
        ]
        let msg = msgs.last(where: { stepProgress >= $0.0 })?.1 ?? msgs[0].1
        return Text(msg)
            .font(.system(.subheadline, design: .rounded, weight: .medium))
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
            .padding(16)
            .frame(maxWidth: .infinity)
            .background(Color.brand.opacity(0.15))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.brand.opacity(0.3), lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}
