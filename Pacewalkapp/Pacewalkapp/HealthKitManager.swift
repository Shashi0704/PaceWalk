import Foundation
import HealthKit
internal import Combine

@MainActor
class HealthKitManager: ObservableObject {
    
    static let shared = HealthKitManager()
    let store = HKHealthStore()
    
    @Published var isAuthorized = false
    @Published var healthStepsToday: Int = 0
    @Published var healthCaloriesToday: Double = 0
    @Published var healthDistanceToday: Double = 0
    
    var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }
    
    private let readTypes: Set<HKObjectType> = [
        HKObjectType.quantityType(forIdentifier: .stepCount)!,
        HKObjectType.quantityType(forIdentifier: .activeEnergyBurned)!,
        HKObjectType.quantityType(forIdentifier: .distanceWalkingRunning)!
    ]
    private let writeTypes: Set<HKSampleType> = [
        HKObjectType.quantityType(forIdentifier: .stepCount)!,
        HKObjectType.quantityType(forIdentifier: .activeEnergyBurned)!,
        HKObjectType.quantityType(forIdentifier: .distanceWalkingRunning)!
    ]
    
    func requestAuthorization() async {
        guard isAvailable else { return }
        do {
            try await store.requestAuthorization(toShare: writeTypes, read: readTypes)
            isAuthorized = true
            await fetchTodayStats()
        } catch { print("HealthKit error: \(error)") }
    }
    
    func fetchTodayStats() async {
        let start = Calendar.current.startOfDay(for: .now)
        let pred = HKQuery.predicateForSamples(withStart: start, end: .now)
        healthStepsToday    = Int(await fetchSum(.stepCount,                unit: .count(),       predicate: pred))
        healthCaloriesToday =     await fetchSum(.activeEnergyBurned,       unit: .kilocalorie(), predicate: pred)
        healthDistanceToday =     await fetchSum(.distanceWalkingRunning,   unit: .meter(),       predicate: pred)
    }
    
    private func fetchSum(_ id: HKQuantityTypeIdentifier, unit: HKUnit, predicate: NSPredicate) async -> Double {
        guard let type = HKQuantityType.quantityType(forIdentifier: id) else { return 0 }
        return await withCheckedContinuation { cont in
            let q = HKStatisticsQuery(quantityType: type, quantitySamplePredicate: predicate, options: .cumulativeSum) { _, s, _ in
                cont.resume(returning: s?.sumQuantity()?.doubleValue(for: unit) ?? 0)
            }
            store.execute(q)
        }
    }
    
    func saveWalkSession(steps: Int, calories: Double, distanceMeters: Double, start: Date, duration: Double) async {
        guard isAuthorized else { return }
        let end = start.addingTimeInterval(duration)
        var samples: [HKQuantitySample] = []
        if let t = HKQuantityType.quantityType(forIdentifier: .stepCount) {
            samples.append(HKQuantitySample(type: t, quantity: HKQuantity(unit: .count(), doubleValue: Double(steps)), start: start, end: end))
        }
        if let t = HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned) {
            samples.append(HKQuantitySample(type: t, quantity: HKQuantity(unit: .kilocalorie(), doubleValue: calories), start: start, end: end))
        }
        if let t = HKQuantityType.quantityType(forIdentifier: .distanceWalkingRunning) {
            samples.append(HKQuantitySample(type: t, quantity: HKQuantity(unit: .meter(), doubleValue: distanceMeters), start: start, end: end))
        }
        try? await store.save(samples)
    }
}
