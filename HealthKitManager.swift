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
    private var observerQueries: [HKObserverQuery] = []
    private var onHealthDataChanged: (() -> Void)?

    @Published var authorizationDenied: Bool = false
    @Published var isAuthorized: Bool = false
    @Published var lastSyncDate: Date?
    @Published var lastSyncError: String?

    private var readTypes: Set<HKObjectType> {
        [
            HKObjectType.quantityType(forIdentifier: .stepCount)!,
            HKObjectType.quantityType(forIdentifier: .activeEnergyBurned)!,
            HKObjectType.quantityType(forIdentifier: .appleExerciseTime)!,
            HKObjectType.quantityType(forIdentifier: .bodyMass)!,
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
                self.enableBackgroundDelivery()
            }
        }
    }

    func startDailySync(onUpdate: @escaping () -> Void) {
        guard isHealthDataAvailable else { return }
        onHealthDataChanged = onUpdate
        guard observerQueries.isEmpty else { return }

        let observedTypes: [HKSampleType] = [
            HKObjectType.quantityType(forIdentifier: .stepCount)!,
            HKObjectType.quantityType(forIdentifier: .activeEnergyBurned)!,
            HKObjectType.quantityType(forIdentifier: .appleExerciseTime)!,
            HKObjectType.workoutType(),
        ]

        for type in observedTypes {
            let query = HKObserverQuery(sampleType: type, predicate: nil) { [weak self] _, completion, error in
                Task { @MainActor in
                    if let error {
                        self?.lastSyncError = error.localizedDescription
                    } else {
                        self?.lastSyncDate = Date()
                        self?.lastSyncError = nil
                        self?.onHealthDataChanged?()
                    }
                    completion()
                }
            }
            observerQueries.append(query)
            store.execute(query)
        }
        enableBackgroundDelivery()
    }

    private func enableBackgroundDelivery() {
        guard isHealthDataAvailable else { return }
        let types: [HKSampleType] = [
            HKObjectType.quantityType(forIdentifier: .stepCount)!,
            HKObjectType.quantityType(forIdentifier: .activeEnergyBurned)!,
            HKObjectType.quantityType(forIdentifier: .appleExerciseTime)!,
            HKObjectType.workoutType(),
        ]
        for type in types {
            store.enableBackgroundDelivery(for: type, frequency: .hourly) { [weak self] success, error in
                Task { @MainActor in
                    if let error {
                        self?.lastSyncError = error.localizedDescription
                    } else if success {
                        self?.lastSyncError = nil
                    }
                }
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

    func fetchLatestBodyMass() async throws -> (kg: Double, date: Date)? {
        guard isHealthDataAvailable else { return nil }
        guard let type = HKQuantityType.quantityType(forIdentifier: .bodyMass) else { return nil }

        return try await withCheckedThrowingContinuation { continuation in
            let sort = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)
            let query = HKSampleQuery(sampleType: type, predicate: nil, limit: 1, sortDescriptors: [sort]) { _, samples, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                guard let sample = samples?.first as? HKQuantitySample else {
                    continuation.resume(returning: nil)
                    return
                }
                let kg = sample.quantity.doubleValue(for: .gramUnit(with: .kilo))
                continuation.resume(returning: (kg: kg, date: sample.startDate))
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
