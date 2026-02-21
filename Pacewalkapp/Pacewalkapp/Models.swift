import SwiftData
import Foundation

@Model
class WalkSession {
    var id: UUID
    var date: Date
    var sessionType: String
    var steps: Int
    var distanceMeters: Double
    var caloriesBurned: Double
    var durationSeconds: Double
    var paceMinPerKm: Double
    var fromLocationName: String
    var toLocationName: String

    init(date: Date = .now, sessionType: String = "tracked", steps: Int = 0,
         distanceMeters: Double = 0, caloriesBurned: Double = 0,
         durationSeconds: Double = 0, paceMinPerKm: Double = 0,
         fromLocationName: String = "", toLocationName: String = "") {
        self.id = UUID(); self.date = date; self.sessionType = sessionType
        self.steps = steps; self.distanceMeters = distanceMeters
        self.caloriesBurned = caloriesBurned; self.durationSeconds = durationSeconds
        self.paceMinPerKm = paceMinPerKm
        self.fromLocationName = fromLocationName; self.toLocationName = toLocationName
    }
}

@Model
class SavedLocation {
    var id: UUID
    var name: String
    var latitude: Double
    var longitude: Double

    init(name: String, latitude: Double, longitude: Double) {
        self.id = UUID(); self.name = name
        self.latitude = latitude; self.longitude = longitude
    }
}

@Model
class UserProfile {
    var id: UUID
    var name: String
    var weightKg: Double
    var heightCm: Double
    var age: Int
    var gender: String
    var dailyStepGoal: Int
    var useMetric: Bool
    var strideLengthCm: Double

    init(name: String = "Athlete", weightKg: Double = 70, heightCm: Double = 170,
         age: Int = 30, gender: String = "male", dailyStepGoal: Int = 8000,
         useMetric: Bool = true, strideLengthCm: Double = 75) {
        self.id = UUID(); self.name = name; self.weightKg = weightKg
        self.heightCm = heightCm; self.age = age; self.gender = gender
        self.dailyStepGoal = dailyStepGoal; self.useMetric = useMetric
        self.strideLengthCm = strideLengthCm
    }

    static func defaultStride(heightCm: Double, gender: String) -> Double {
        gender == "female" ? heightCm * 0.413 : heightCm * 0.415
    }
}
