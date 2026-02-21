import Foundation
import CoreLocation

struct WalkCalculator {

    static func steps(distanceMeters: Double, strideLengthCm: Double) -> Int {
        guard strideLengthCm > 0 else { return 0 }
        return Int(distanceMeters / (strideLengthCm / 100.0))
    }

    static func distance(steps: Int, strideLengthCm: Double) -> Double {
        Double(steps) * (strideLengthCm / 100.0)
    }

    static func duration(distanceMeters: Double, paceMinPerKm: Double) -> Double {
        (distanceMeters / 1000.0) * paceMinPerKm * 60.0
    }

    static func calories(distanceMeters: Double, weightKg: Double, paceMinPerKm: Double) -> Double {
        let met: Double
        switch paceMinPerKm {
        case ..<8:   met = 5.0
        case 8..<11: met = 3.5
        default:     met = 2.5
        }
        let hours = duration(distanceMeters: distanceMeters, paceMinPerKm: paceMinPerKm) / 3600.0
        return met * weightKg * hours
    }

    static func haversineDistance(from: CLLocationCoordinate2D, to: CLLocationCoordinate2D) -> Double {
        let R = 6371000.0
        let lat1 = from.latitude * .pi / 180, lat2 = to.latitude * .pi / 180
        let dLat = (to.latitude - from.latitude) * .pi / 180
        let dLon = (to.longitude - from.longitude) * .pi / 180
        let a = sin(dLat/2)*sin(dLat/2) + cos(lat1)*cos(lat2)*sin(dLon/2)*sin(dLon/2)
        return R * 2 * atan2(sqrt(a), sqrt(1-a))
    }

    static func formatDuration(_ seconds: Double) -> String {
        let t = Int(seconds)
        let h = t / 3600, m = (t % 3600) / 60, s = t % 60
        if h > 0 { return String(format: "%dh %02dm", h, m) }
        if m > 0 { return String(format: "%dm %02ds", m, s) }
        return String(format: "%ds", s)
    }

    static func formatDistance(_ meters: Double, metric: Bool) -> String {
        if metric {
            return meters >= 1000 ? String(format: "%.2f km", meters/1000) : String(format: "%.0f m", meters)
        } else {
            let miles = meters / 1609.344
            return miles >= 1 ? String(format: "%.2f mi", miles) : String(format: "%.0f ft", meters*3.28084)
        }
    }
}

struct PacePreset: Identifiable {
    let id = UUID()
    let name: String
    let icon: String
    let minPerKm: Double

    static let presets: [PacePreset] = [
        PacePreset(name: "Slow Stroll",  icon: "tortoise.fill",          minPerKm: 15),
        PacePreset(name: "Casual Walk",  icon: "figure.walk",             minPerKm: 12),
        PacePreset(name: "Brisk Walk",   icon: "figure.walk.motion",      minPerKm: 9),
        PacePreset(name: "Power Walk",   icon: "hare.fill",               minPerKm: 7),
        PacePreset(name: "Custom",       icon: "slider.horizontal.3",     minPerKm: 0)
    ]
}
