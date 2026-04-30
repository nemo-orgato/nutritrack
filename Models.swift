import Foundation
import SwiftData

enum MealKind: String, CaseIterable, Identifiable {
    case breakfast, lunch, dinner, snacks
    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .breakfast: return "Breakfast"
        case .lunch: return "Lunch"
        case .dinner: return "Dinner"
        case .snacks: return "Snacks"
        }
    }
}

@Model
final class UserSettings {
    var calorieGoal: Int
    var proteinGoal: Int
    var carbsGoal: Int
    var fatGoal: Int
    var userName: String
    var heightCm: Double?
    var weightUnitIsKg: Bool
    var syncWeightToHealth: Bool

    init(
        calorieGoal: Int = 2000,
        proteinGoal: Int = 150,
        carbsGoal: Int = 200,
        fatGoal: Int = 65,
        userName: String = "",
        heightCm: Double? = nil,
        weightUnitIsKg: Bool = true,
        syncWeightToHealth: Bool = true
    ) {
        self.calorieGoal = calorieGoal
        self.proteinGoal = proteinGoal
        self.carbsGoal = carbsGoal
        self.fatGoal = fatGoal
        self.userName = userName
        self.heightCm = heightCm
        self.weightUnitIsKg = weightUnitIsKg
        self.syncWeightToHealth = syncWeightToHealth
    }
}

@Model
final class CustomFood {
    var name: String
    var calories: Int
    var servingLabel: String
    var protein: Double
    var carbs: Double
    var fat: Double
    var createdAt: Date

    init(
        name: String,
        calories: Int,
        servingLabel: String = "1 serving",
        protein: Double = 0,
        carbs: Double = 0,
        fat: Double = 0
    ) {
        self.name = name
        self.calories = calories
        self.servingLabel = servingLabel
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
        self.createdAt = Date()
    }
}

@Model
final class DayLog {
    @Attribute(.unique) var dayStart: Date
    var workoutType: String?
    var workoutDurationMin: Int
    var workoutCalories: Int
    var workoutSteps: Int
    @Relationship(deleteRule: .cascade, inverse: \MealEntry.dayLog)
    var mealEntries: [MealEntry]

    init(
        dayStart: Date,
        mealEntries: [MealEntry] = [],
        workoutType: String? = nil,
        workoutDurationMin: Int = 0,
        workoutCalories: Int = 0,
        workoutSteps: Int = 0
    ) {
        self.dayStart = dayStart
        self.mealEntries = mealEntries
        self.workoutType = workoutType
        self.workoutDurationMin = workoutDurationMin
        self.workoutCalories = workoutCalories
        self.workoutSteps = workoutSteps
    }
}

@Model
final class MealEntry {
    var mealKindRaw: String
    var foodName: String
    var calories: Int
    var servings: Double
    var protein: Int
    var carbs: Int
    var fat: Int
    var dayLog: DayLog?

    var mealKind: MealKind {
        get { MealKind(rawValue: mealKindRaw) ?? .breakfast }
        set { mealKindRaw = newValue.rawValue }
    }

    init(
        mealKind: MealKind,
        foodName: String,
        calories: Int,
        servings: Double = 1,
        protein: Int = 0,
        carbs: Int = 0,
        fat: Int = 0,
        dayLog: DayLog? = nil
    ) {
        self.mealKindRaw = mealKind.rawValue
        self.foodName = foodName
        self.calories = calories
        self.servings = servings
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
        self.dayLog = dayLog
    }
}

@Model
final class WeightEntry {
    @Attribute(.unique) var dayStart: Date
    var kgValue: Double
    var note: String?

    init(dayStart: Date, kgValue: Double, note: String? = nil) {
        self.dayStart = dayStart
        self.kgValue = kgValue
        self.note = note
    }
}
