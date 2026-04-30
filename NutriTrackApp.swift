import SwiftUI
import SwiftData

@main
struct NutriTrackApp: App {
    var body: some Scene {
        WindowGroup {
            RootTabView()
        }
        .modelContainer(for: [UserSettings.self, CustomFood.self, DayLog.self, MealEntry.self, WeightEntry.self])
    }
}
