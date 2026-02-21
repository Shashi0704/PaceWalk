import SwiftUI
import SwiftData

struct ContentView: View {
    @Query private var profiles: [UserProfile]
    @Environment(\.modelContext) private var context
    @StateObject private var tracker      = StepTrackerViewModel()
    @StateObject private var healthKit    = HealthKitManager.shared
    @StateObject private var achievements = AchievementEngine.shared
    @State private var selectedTab        = 0
    @State private var showOnboarding     = false
    @State private var showAchievementToast = false

    var profile: UserProfile? { profiles.first }

    var body: some View {
        Group {
            if showOnboarding || profiles.isEmpty {
                OnboardingView(showOnboarding: $showOnboarding)
            } else {
                mainTabs
            }
        }
        .onAppear {
            if profiles.isEmpty {
                showOnboarding = true
            } else if let p = profiles.first {
                tracker.configure(profile: p)
                Task { await healthKit.requestAuthorization() }
            }
        }
        .preferredColorScheme(.dark)
        // Achievement toast overlay
        .overlay {
            if showAchievementToast, let a = achievements.newlyUnlocked {
                withAnimation(.spring()) {
                    AchievementToast(achievement: a, show: $showAchievementToast)
                }
            }
        }
        .onChange(of: achievements.newlyUnlocked?.id) { _ in
            if achievements.newlyUnlocked != nil {
                withAnimation { showAchievementToast = true }
            }
        }
    }

    @ViewBuilder
    var mainTabs: some View {
        TabView(selection: $selectedTab) {
            DashboardView(tracker: tracker, healthKit: healthKit)
                .tabItem { Label("Today", systemImage: "house.fill") }
                .tag(0)

            PlannerView()
                .tabItem { Label("Planner", systemImage: "map.fill") }
                .tag(1)

            TrackerView(tracker: tracker, achievements: achievements)
                .tabItem { Label("Track", systemImage: "figure.walk.motion") }
                .tag(2)

            HistoryView()
                .tabItem { Label("History", systemImage: "clock.fill") }
                .tag(3)

            AchievementsView(engine: achievements, tracker: tracker)
                .tabItem { Label("Badges", systemImage: "medal.fill") }
                .tag(4)

            ProfileView()
                .tabItem { Label("Profile", systemImage: "person.fill") }
                .tag(5)
        }
        .tint(Color.brand)
    }
}

// MARK: - Design System
extension Color {
    static let brand      = Color(red: 0.18, green: 0.85, blue: 0.60)
    static let brandDark  = Color(red: 0.08, green: 0.55, blue: 0.38)
    static let surface    = Color(red: 0.10, green: 0.11, blue: 0.13)
    static let card       = Color(red: 0.14, green: 0.16, blue: 0.18)
    static let textSub    = Color(white: 0.55)
}

// MARK: - Reusable Components
struct StatCard: View {
    let title: String
    let value: String
    let unit: String
    let icon: String
    var color: Color = .brand

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: icon).foregroundStyle(color).font(.caption)
                Text(title).font(.caption).foregroundStyle(Color.textSub)
            }
            Text(value)
                .font(.system(.title2, design: .rounded, weight: .bold))
                .foregroundStyle(Color.white)
            Text(unit).font(.caption2).foregroundStyle(Color.textSub)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.card)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

struct RingView: View {
    let progress: Double
    let size: CGFloat
    let lineWidth: CGFloat
    var color: Color = .brand

    var body: some View {
        ZStack {
            Circle().stroke(color.opacity(0.15), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: min(progress, 1.0))
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.spring(duration: 0.8), value: progress)
        }
        .frame(width: size, height: size)
    }
}

