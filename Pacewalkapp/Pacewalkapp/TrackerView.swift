import SwiftUI
import SwiftData

struct TrackerView: View {
    @ObservedObject var tracker: StepTrackerViewModel
    @ObservedObject var achievements: AchievementEngine
    @Environment(\.modelContext) private var context
    @Query private var profiles: [UserProfile]
    @Query(sort: \WalkSession.date, order: .reverse) private var sessions: [WalkSession]

    @State private var showSaved = false

    var profile: UserProfile? { profiles.first }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Spacer()

                // Central ring
                ZStack {
                    if tracker.isTracking {
                        Circle()
                            .fill(Color.brand.opacity(0.08))
                            .frame(width: 280, height: 280)
                            .scaleEffect(tracker.isTracking ? 1.1 : 1.0)
                            .animation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true), value: tracker.isTracking)
                    }

                    RingView(
                        progress: tracker.isTracking ? min(1, Double(tracker.sessionSteps) / 5000.0) : 0,
                        size: 240, lineWidth: 20
                    )

                    VStack(spacing: 6) {
                        Image(systemName: tracker.isTracking ? "figure.walk.motion" : "figure.stand")
                            .font(.system(size: 40))
                            .foregroundStyle(Color.brand)
                            .symbolEffect(.pulse, isActive: tracker.isTracking)

                        Text(tracker.isTracking ? "\(tracker.sessionSteps)" : "Ready")
                            .font(.system(size: 52, weight: .black, design: .rounded))
                            .foregroundStyle(.white)

                        Text(tracker.isTracking ? "steps this session" : "Press Start to track")
                            .font(.subheadline)
                            .foregroundStyle(Color.textSub)

                        if tracker.isTracking {
                            Text(WalkCalculator.formatDuration(tracker.sessionDuration))
                                .font(.system(.caption, design: .monospaced, weight: .medium))
                                .foregroundStyle(Color.brand)
                                .padding(.top, 2)
                        }
                    }
                }
                .padding(.vertical, 24)

                // Session stats
                if tracker.isTracking {
                    sessionStatsRow
                        .padding(.horizontal)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                Spacer()

                // Controls
                HStack(spacing: 20) {
                    if tracker.isTracking {
                        Button {
                            saveAndStop()
                        } label: {
                            Label("Stop & Save", systemImage: "stop.circle.fill")
                                .font(.system(.headline, design: .rounded, weight: .bold))
                                .foregroundStyle(.black)
                                .padding(.vertical, 16)
                                .frame(maxWidth: .infinity)
                                .background(Color.brand)
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                    } else {
                        Button {
                            tracker.startSession()
                        } label: {
                            Label("Start Walk", systemImage: "play.circle.fill")
                                .font(.system(.headline, design: .rounded, weight: .bold))
                                .foregroundStyle(.black)
                                .padding(.vertical, 16)
                                .frame(maxWidth: .infinity)
                                .background(Color.brand)
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                        .disabled(!tracker.isAvailable)
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 32)
                .animation(.spring(), value: tracker.isTracking)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Live Tracker")
            .navigationBarTitleDisplayMode(.large)
            .alert("Session saved! 🎉", isPresented: $showSaved) { Button("Great!") {} }
        }
    }

    func saveAndStop() {
        guard let session = tracker.stopSession() else { return }
        if let p = profile { tracker.configure(profile: p) }
        context.insert(session)
        try? context.save()

        // Save to HealthKit
        Task {
            await HealthKitManager.shared.saveWalkSession(
                steps: session.steps,
                calories: session.caloriesBurned,
                distanceMeters: session.distanceMeters,
                start: session.date,
                duration: session.durationSeconds
            )
        }

        // Evaluate achievements
        let allSessions = (try? context.fetch(FetchDescriptor<WalkSession>())) ?? []
        achievements.evaluate(
            sessions: allSessions,
            todaySteps: tracker.todaySteps,
            goal: profile?.dailyStepGoal ?? 8000
        )

        showSaved = true
    }

    var sessionStatsRow: some View {
        HStack(spacing: 12) {
            miniStat(label: "Distance",
                     value: WalkCalculator.formatDistance(tracker.sessionDistance, metric: profile?.useMetric ?? true),
                     icon: "arrow.left.arrow.right", color: .blue)
            miniStat(label: "Calories",
                     value: String(format: "%.0f kcal", tracker.sessionCalories),
                     icon: "flame.fill", color: .orange)
        }
    }

    func miniStat(label: String, value: String, icon: String, color: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon).foregroundStyle(color).font(.caption)
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.caption2).foregroundStyle(Color.textSub)
                Text(value).font(.system(.caption, design: .rounded, weight: .bold)).foregroundStyle(.white)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.card)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
