import Foundation
import HealthKit

struct ActivitySummary: Sendable {
    var steps: Int
    var activeEnergyKcal: Int
    var exerciseMinutes: Int
}

@MainActor
final class HealthKitManager: ObservableObject {
    private let store = HKHealthStore()

    @Published var authorizationDenied: Bool = false
    @Published var isAuthorized: Bool = false

    private var readTypes: Set<HKObjectType> {
        [
            HKObjectType.quantityType(forIdentifier: .stepCount)!,
            HKObjectType.quantityType(forIdentifier: .activeEnergyBurned)!,
            HKObjectType.quantityType(forIdentifier: .appleExerciseTime)!,
            HKObjectType.workoutType(),
        ]
    }

    private var writeTypes: Set<HKSampleType> {
        [HKObjectType.quantityType(forIdentifier: .bodyMass)!]
    }

    var isHealthDataAvailable: Bool {
        HKHealthStore.isHealthDataAvailable()
    }

    func requestAuthorization() {
        guard isHealthDataAvailable else { return }
        store.requestAuthorization(toShare: writeTypes, read: readTypes) { [weak self] _, _ in
            Task { @MainActor in
                guard let self else { return }
                let sampleType = HKQuantityType.quantityType(forIdentifier: .stepCount)!
                let status = self.store.authorizationStatus(for: sampleType)
                self.isAuthorized = status == .sharingAuthorized
                self.authorizationDenied = status == .sharingDenied
            }
        }
    }

    func fetchActivity(for date: Date) async throws -> ActivitySummary {
        guard isHealthDataAvailable else {
            return ActivitySummary(steps: 0, activeEnergyKcal: 0, exerciseMinutes: 0)
        }
        let cal = CalendarHelpers.calendar
        let start = cal.startOfDay(for: date)
        guard let end = cal.date(byAdding: .day, value: 1, to: start) else {
            return ActivitySummary(steps: 0, activeEnergyKcal: 0, exerciseMinutes: 0)
        }
        let pred = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)

        async let steps = quantitySum(identifier: .stepCount, unit: .count(), predicate: pred)
        async let energy = quantitySum(identifier: .activeEnergyBurned, unit: .kilocalorie(), predicate: pred)
        async let exerciseMin = quantitySum(identifier: .appleExerciseTime, unit: .minute(), predicate: pred)

        let s = try await steps
        let e = try await energy
        let m = try await exerciseMin

        return ActivitySummary(
            steps: Int(s),
            activeEnergyKcal: Int(e.rounded()),
            exerciseMinutes: Int(m.rounded())
        )
    }

    private func quantitySum(identifier: HKQuantityTypeIdentifier, unit: HKUnit, predicate: NSPredicate) async throws -> Double {
        try await withCheckedThrowingContinuation { continuation in
            guard let qType = HKQuantityType.quantityType(forIdentifier: identifier) else {
                continuation.resume(returning: 0)
                return
            }
            let query = HKStatisticsQuery(quantityType: qType, quantitySamplePredicate: predicate, options: .cumulativeSum) { _, result, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                let sum = result?.sumQuantity()?.doubleValue(for: unit) ?? 0
                continuation.resume(returning: sum)
            }
            store.execute(query)
        }
    }

    func saveBodyMass(kg: Double, at date: Date) async throws {
        guard isHealthDataAvailable else { return }
        guard let type = HKQuantityType.quantityType(forIdentifier: .bodyMass) else { return }
        let quantity = HKQuantity(unit: .gramUnit(with: .kilo), doubleValue: kg)
        let sample = HKQuantitySample(type: type, quantity: quantity, start: date, end: date)
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            store.save(sample) { success, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume()
                }
            }
        }
    }
}
