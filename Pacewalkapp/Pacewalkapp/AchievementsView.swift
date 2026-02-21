import SwiftUI
import SwiftData
internal import Combine

// MARK: - Achievement Definition
struct Achievement: Identifiable {
    let id: String
    let title: String
    let description: String
    let icon: String
    let color: Color
    let requirement: String
    var isUnlocked: Bool = false
    var unlockedDate: Date?
}

// MARK: - Achievement Engine
class AchievementEngine: ObservableObject {
    let objectWillChange = ObservableObjectPublisher()
    
    @Published var achievements: [Achievement] = []
    @Published var newlyUnlocked: Achievement?
    @Published var currentStreak: Int = 0
    @Published var longestStreak: Int = 0
    @Published var totalDaysActive: Int = 0

    private let defaults = UserDefaults.standard

    static let shared = AchievementEngine()

    init() {
        // Ensure all stored properties are initialized before using self
        self.achievements = []
        self.newlyUnlocked = nil
        self.currentStreak = 0
        self.longestStreak = 0
        self.totalDaysActive = 0
        // After initialization, load persisted achievements
        loadAchievements()
    }

    // MARK: - Evaluate from sessions
    func evaluate(sessions: [WalkSession], todaySteps: Int, goal: Int) {
        computeStreaks(sessions: sessions)
        checkAchievements(sessions: sessions, todaySteps: todaySteps, goal: goal)
    }

    private func computeStreaks(sessions: [WalkSession]) {
        // Get unique active days (tracked sessions)
        let calendar = Calendar.current
        let activeDays = Set(sessions
            .filter { $0.sessionType == "tracked" }
            .map { calendar.startOfDay(for: $0.date) })

        totalDaysActive = activeDays.count

        // Compute current streak (consecutive days including today)
        var streak = 0
        var day = calendar.startOfDay(for: .now)
        while activeDays.contains(day) {
            streak += 1
            day = calendar.date(byAdding: .day, value: -1, to: day)!
        }
        currentStreak = streak

        // Longest streak
        let sortedDays = activeDays.sorted()
        var maxStreak = 0, cur = 0
        var prev: Date?
        for d in sortedDays {
            if let p = prev, calendar.dateComponents([.day], from: p, to: d).day == 1 {
                cur += 1
            } else { cur = 1 }
            maxStreak = max(maxStreak, cur)
            prev = d
        }
        longestStreak = maxStreak
        defaults.set(longestStreak, forKey: "longestStreak")
    }

    private func checkAchievements(sessions: [WalkSession], todaySteps: Int, goal: Int) {
        let totalSteps = sessions.reduce(0) { $0 + $1.steps }
        let totalSessions = sessions.count
        let totalDist = sessions.reduce(0.0) { $0 + $1.distanceMeters }
        let goalReached = todaySteps >= goal && goal > 0

        for i in achievements.indices {
            guard !achievements[i].isUnlocked else { continue }
            let unlock: Bool
            switch achievements[i].id {
            case "first_walk":      unlock = totalSessions >= 1
            case "goal_first":      unlock = goalReached
            case "steps_10k_day":  unlock = todaySteps >= 10_000
            case "streak_3":        unlock = currentStreak >= 3
            case "streak_7":        unlock = currentStreak >= 7
            case "streak_30":       unlock = currentStreak >= 30
            case "total_50k":       unlock = totalSteps >= 50_000
            case "total_100k":      unlock = totalSteps >= 100_000
            case "total_500k":      unlock = totalSteps >= 500_000
            case "sessions_10":     unlock = totalSessions >= 10
            case "sessions_50":     unlock = totalSessions >= 50
            case "dist_10km":       unlock = totalDist >= 10_000
            case "dist_50km":       unlock = totalDist >= 50_000
            case "dist_marathon":   unlock = totalDist >= 42_195
            default:                unlock = false
            }

            if unlock {
                achievements[i].isUnlocked = true
                achievements[i].unlockedDate = .now
                saveUnlocked(id: achievements[i].id)
                newlyUnlocked = achievements[i]
            }
        }
    }

    private func loadAchievements() {
        let unlocked = defaults.stringArray(forKey: "unlockedAchievements") ?? []
        achievements = Self.allAchievements.map { a in
            var copy = a
            copy.isUnlocked = unlocked.contains(a.id)
            return copy
        }
        longestStreak = defaults.integer(forKey: "longestStreak")
    }

    private func saveUnlocked(id: String) {
        var unlocked = defaults.stringArray(forKey: "unlockedAchievements") ?? []
        if !unlocked.contains(id) { unlocked.append(id) }
        defaults.set(unlocked, forKey: "unlockedAchievements")
    }

    // MARK: - All achievements catalog
    static let allAchievements: [Achievement] = [
        Achievement(id: "first_walk",    title: "First Steps",       description: "Complete your first tracked walk",             icon: "figure.walk",         color: .brand,  requirement: "1 session"),
        Achievement(id: "goal_first",    title: "Goal Getter",       description: "Hit your daily step goal for the first time",  icon: "target",              color: .green,  requirement: "Reach daily goal"),
        Achievement(id: "steps_10k_day", title: "10K Day",           description: "Walk 10,000 steps in a single day",            icon: "10.circle.fill",      color: .blue,   requirement: "10,000 steps/day"),
        Achievement(id: "streak_3",      title: "Hat Trick",         description: "Walk 3 days in a row",                        icon: "flame",               color: .orange, requirement: "3-day streak"),
        Achievement(id: "streak_7",      title: "Week Warrior",      description: "Walk every day for a week",                   icon: "flame.fill",          color: .red,    requirement: "7-day streak"),
        Achievement(id: "streak_30",     title: "Month Master",      description: "30 consecutive active days",                  icon: "calendar.badge.checkmark", color: .purple, requirement: "30-day streak"),
        Achievement(id: "total_50k",     title: "50K Club",          description: "Walk 50,000 steps lifetime",                  icon: "star.fill",           color: .yellow, requirement: "50,000 total steps"),
        Achievement(id: "total_100k",    title: "Century Walker",    description: "100,000 steps lifetime",                      icon: "medal.fill",          color: .orange, requirement: "100,000 total steps"),
        Achievement(id: "total_500k",    title: "Half Million",      description: "500,000 steps lifetime — legendary!",         icon: "crown.fill",          color: .yellow, requirement: "500,000 total steps"),
        Achievement(id: "sessions_10",   title: "Regular Walker",    description: "Complete 10 walk sessions",                   icon: "checkmark.seal.fill", color: .teal,   requirement: "10 sessions"),
        Achievement(id: "sessions_50",   title: "Dedicated",         description: "Complete 50 walk sessions",                   icon: "rosette",             color: .indigo, requirement: "50 sessions"),
        Achievement(id: "dist_10km",     title: "10KM Total",        description: "Walk 10 km lifetime",                         icon: "arrow.right.to.line", color: .cyan,   requirement: "10 km lifetime"),
        Achievement(id: "dist_50km",     title: "50KM Legend",       description: "Walk 50 km lifetime",                         icon: "road.lanes",          color: .mint,   requirement: "50 km lifetime"),
        Achievement(id: "dist_marathon", title: "Marathon Walker",   description: "Walk a marathon distance total (42.2 km)",    icon: "figure.run",          color: .pink,   requirement: "42.195 km lifetime"),
    ]
}

// MARK: - Achievements & Streaks View
struct AchievementsView: View {
    @Query(sort: \WalkSession.date, order: .reverse) private var sessions: [WalkSession]
    @Query private var profiles: [UserProfile]
    @ObservedObject var engine: AchievementEngine
    @ObservedObject var tracker: StepTrackerViewModel

    var profile: UserProfile? { profiles.first }

    var unlocked: [Achievement] { engine.achievements.filter { $0.isUnlocked } }
    var locked: [Achievement]   { engine.achievements.filter { !$0.isUnlocked } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {

                    // Streak banner
                    streakBanner

                    // Progress summary
                    progressRow

                    // Unlocked
                    if !unlocked.isEmpty {
                        achievementSection(title: "🏆 Unlocked (\(unlocked.count))", items: unlocked)
                    }

                    // Locked
                    achievementSection(title: "🔒 Locked (\(locked.count))", items: locked)

                    Spacer(minLength: 40)
                }
                .padding(.horizontal)
                .padding(.top, 12)
            }
            .background(Color.black)
            .navigationTitle("Achievements")
            .navigationBarTitleDisplayMode(.large)
            .onAppear {
                engine.evaluate(sessions: sessions, todaySteps: tracker.todaySteps, goal: profile?.dailyStepGoal ?? 8000)
            }
        }
    }

    var streakBanner: some View {
        HStack(spacing: 20) {
            streakStat(value: "\(engine.currentStreak)", label: "Current\nStreak", icon: "flame.fill", color: .orange)
            Divider().frame(height: 50).background(Color.surface)
            streakStat(value: "\(engine.longestStreak)", label: "Longest\nStreak", icon: "crown.fill", color: .yellow)
            Divider().frame(height: 50).background(Color.surface)
            streakStat(value: "\(engine.totalDaysActive)", label: "Active\nDays", icon: "calendar", color: .brand)
        }
        .padding(20)
        .background(
            LinearGradient(colors: [.orange.opacity(0.15), Color.card], startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.orange.opacity(0.2), lineWidth: 1))
    }

    func streakStat(value: String, label: String, icon: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon).foregroundStyle(color).font(.title2)
            Text(value)
                .font(.system(.title, design: .rounded, weight: .black))
                .foregroundStyle(.white)
            Text(label)
                .font(.caption2)
                .foregroundStyle(Color.textSub)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }

    var progressRow: some View {
        HStack(spacing: 12) {
            progressPill(value: "\(unlocked.count)/\(engine.achievements.count)", label: "Badges", color: .brand)
            progressPill(value: "\(Int(Double(unlocked.count) / Double(engine.achievements.count) * 100))%", label: "Complete", color: .purple)
        }
    }

    func progressPill(value: String, label: String, color: Color) -> some View {
        HStack {
            Text(value)
                .font(.system(.title3, design: .rounded, weight: .bold))
                .foregroundStyle(color)
            Text(label)
                .font(.subheadline)
                .foregroundStyle(Color.textSub)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Color.card)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    func achievementSection(title: String, items: [Achievement]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(.subheadline, design: .rounded, weight: .bold))
                .foregroundStyle(Color.textSub)

            LazyVGrid(columns: [.init(), .init()], spacing: 12) {
                ForEach(items) { a in
                    AchievementCard(achievement: a)
                }
            }
        }
    }
}

struct AchievementCard: View {
    let achievement: Achievement

    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(achievement.isUnlocked ? achievement.color.opacity(0.2) : Color.surface)
                    .frame(width: 56, height: 56)
                Image(systemName: achievement.icon)
                    .font(.title2)
                    .foregroundStyle(achievement.isUnlocked ? achievement.color : Color.textSub)
            }

            Text(achievement.title)
                .font(.system(.caption, design: .rounded, weight: .bold))
                .foregroundStyle(achievement.isUnlocked ? .white : .textSub)
                .multilineTextAlignment(.center)
                .lineLimit(2)

            Text(achievement.isUnlocked ? "Unlocked!" : achievement.requirement)
                .font(.caption2)
                .foregroundStyle(achievement.isUnlocked ? achievement.color : Color.textSub.opacity(0.6))
                .multilineTextAlignment(.center)
                .lineLimit(2)
        }
        .padding(14)
        .frame(maxWidth: .infinity)
        .background(achievement.isUnlocked
            ? achievement.color.opacity(0.08)
            : Color.card)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(achievement.isUnlocked ? achievement.color.opacity(0.3) : Color.clear, lineWidth: 1)
        )
        .opacity(achievement.isUnlocked ? 1 : 0.5)
    }
}

// MARK: - Achievement Toast Overlay
struct AchievementToast: View {
    let achievement: Achievement
    @Binding var show: Bool

    var body: some View {
        VStack {
            Spacer()
            HStack(spacing: 14) {
                ZStack {
                    Circle().fill(achievement.color.opacity(0.2)).frame(width: 48, height: 48)
                    Image(systemName: achievement.icon).font(.title2).foregroundStyle(achievement.color)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Achievement Unlocked!")
                        .font(.caption).foregroundStyle(Color.textSub)
                    Text(achievement.title)
                        .font(.system(.subheadline, design: .rounded, weight: .bold))
                        .foregroundStyle(.white)
                    Text(achievement.description)
                        .font(.caption2).foregroundStyle(Color.textSub).lineLimit(2)
                }
                Spacer()
            }
            .padding(16)
            .background(Color.card)
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(achievement.color.opacity(0.4), lineWidth: 1))
            .shadow(color: achievement.color.opacity(0.3), radius: 12, y: 4)
            .padding(.horizontal)
            .padding(.bottom, 100)
        }
        .transition(.move(edge: .bottom).combined(with: .opacity))
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                withAnimation { show = false }
            }
        }
    }
}

