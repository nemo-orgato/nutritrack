import SwiftData
import SwiftUI

struct RootTabView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var toast: String?
    @StateObject private var health = HealthKitManager()

    var body: some View {
        TabView {
            HomeView(health: health, toast: $toast)
                .tabItem { Label("Home", systemImage: "house.fill") }
            FoodLibraryView(toast: $toast)
                .tabItem { Label("Foods", systemImage: "plus") }
            WeightView(health: health, toast: $toast)
                .tabItem { Label("Weight", systemImage: "scalemass") }
            AppSettingsView(toast: $toast)
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .tint(AppColor.accent)
        .onAppear {
            do {
                _ = try Persistence.ensureSettings(in: modelContext)
            } catch {}
        }
        .toast(message: $toast)
    }
}
