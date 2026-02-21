import Foundation
import CoreMotion
import WidgetKit
internal import Combine

@MainActor
class StepTrackerViewModel: ObservableObject {

    private let pedometer = CMPedometer()

    // MARK: - Published Properties

    @Published var todaySteps: Int = 0
    @Published var todayDistance: Double = 0
    @Published var todayCalories: Double = 0

    @Published var sessionSteps: Int = 0
    @Published var sessionDistance: Double = 0
    @Published var sessionCalories: Double = 0
    @Published var sessionDuration: Double = 0
    @Published var isTracking: Bool = false

    private var sessionStartDate: Date?
    private var timer: Timer?
    private(set) var profile: UserProfile?

    var isAvailable: Bool {
        CMPedometer.isStepCountingAvailable()
    }

    // MARK: - Configure

    func configure(profile: UserProfile) {
        self.profile = profile
        startDailyUpdates()
    }

    // MARK: - Daily Updates

    private func startDailyUpdates() {
        guard isAvailable else { return }

        let startOfDay = Calendar.current.startOfDay(for: Date())

        pedometer.startUpdates(from: startOfDay) { [weak self] data, error in
            guard let self = self,
                  let data = data,
                  error == nil else { return }

            Task { @MainActor in
                self.todaySteps = data.numberOfSteps.intValue
                self.todayDistance = data.distance?.doubleValue ?? 0

                // ✅ FIXED: Estimate calories using steps
                if let profile = self.profile {
                    let estimatedHours = Double(self.todaySteps) / 6000.0
                    self.todayCalories = 3.5 * profile.weightKg * estimatedHours
                }

                self.writeToWidget()
            }
        }
    }

    // MARK: - Start Session

    func startSession() {
        guard isAvailable, !isTracking else { return }

        sessionStartDate = Date()
        isTracking = true

        sessionSteps = 0
        sessionDistance = 0
        sessionCalories = 0
        sessionDuration = 0

        pedometer.startUpdates(from: Date()) { [weak self] data, error in
            guard let self = self,
                  let data = data,
                  error == nil else { return }

            Task { @MainActor in
                self.sessionSteps = data.numberOfSteps.intValue
                self.sessionDistance = data.distance?.doubleValue ?? 0
            }
        }

        // ✅ Duration Timer
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self = self,
                  let start = self.sessionStartDate else { return }

            Task { @MainActor in
                self.sessionDuration = Date().timeIntervalSince(start)

                // ✅ FIXED: Calculate calories using duration
                if let profile = self.profile {
                    let hours = self.sessionDuration / 3600.0
                    self.sessionCalories = 3.5 * profile.weightKg * hours
                }
            }
        }
    }

    // MARK: - Stop Session

    func stopSession() -> WalkSession? {
        guard isTracking,
              let start = sessionStartDate,
              let profile = profile else { return nil }

        isTracking = false
        pedometer.stopUpdates()
        timer?.invalidate()
        timer = nil

        let distance = sessionDistance > 0
        ? sessionDistance
        : WalkCalculator.distance(
            steps: sessionSteps,
            strideLengthCm: profile.strideLengthCm
        )

        return WalkSession(
            date: start,
            sessionType: "tracked",
            steps: sessionSteps,
            distanceMeters: distance,
            caloriesBurned: sessionCalories,
            durationSeconds: sessionDuration,
            paceMinPerKm: sessionDuration > 0
                ? (sessionDuration / 60.0) / max(0.001, distance / 1000.0)
                : 0
        )
    }

    // MARK: - Widget Sync

    func writeToWidget() {
        let defaults = UserDefaults(suiteName: "group.com.yourname.pacewalk")

        defaults?.set(todaySteps, forKey: "todaySteps")
        defaults?.set(todayCalories, forKey: "todayCalories")
        defaults?.set(todayDistance, forKey: "todayDistance")

        if let goal = profile?.dailyStepGoal {
            defaults?.set(goal, forKey: "dailyGoal")
        }

        WidgetCenter.shared.reloadAllTimelines()
    }
}
