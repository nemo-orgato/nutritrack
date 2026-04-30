import SwiftData
import SwiftUI
import UIKit

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \DayLog.dayStart, order: .reverse) private var dayLogs: [DayLog]
    @ObservedObject var health: HealthKitManager
    @Binding var toast: String?

    @State private var selectedDate = CalendarHelpers.startOfDay(for: Date())
    @State private var activity = ActivitySummary(steps: 0, activeEnergyKcal: 0, exerciseMinutes: 0)
    @State private var showMealFood = false
    @State private var activeMeal: MealKind = .breakfast
    @State private var showWorkout = false

    private var settings: UserSettings {
        (try? Persistence.ensureSettings(in: modelContext)) ?? UserSettings()
    }

    private var activeLog: DayLog? {
        let s = CalendarHelpers.startOfDay(for: selectedDate)
        return dayLogs.first { CalendarHelpers.isSameDay($0.dayStart, s) }
    }

    private var foodCalories: Int {
        guard let log = activeLog else { return 0 }
        return log.mealEntries.reduce(0) { $0 + $1.calories }
    }

    private var proteinT: Int {
        guard let log = activeLog else { return 0 }
        return log.mealEntries.reduce(0) { $0 + $1.protein }
    }

    private var carbsT: Int {
        guard let log = activeLog else { return 0 }
        return log.mealEntries.reduce(0) { $0 + $1.carbs }
    }

    private var fatT: Int {
        guard let log = activeLog else { return 0 }
        return log.mealEntries.reduce(0) { $0 + $1.fat }
    }

    /// Prefer Apple Health active energy when available; otherwise manual workout calories from DayLog.
    private var exerciseCalories: Int {
        let manual = activeLog?.workoutCalories ?? 0
        if health.isHealthDataAvailable {
            let hk = activity.activeEnergyKcal
            return hk > 0 ? hk : manual
        }
        return manual
    }

    private var remainingCalories: Int {
        settings.calorieGoal - foodCalories + exerciseCalories
    }

    private var ringProgress: CGFloat {
        let g = max(settings.calorieGoal, 1)
        return min(CGFloat(foodCalories) / CGFloat(g), 1)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppColor.bg.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        headerBlock
                        dateNav
                        calorieHero
                        macroRow
                        activityBlock
                        logWorkoutButton
                        mealsSection
                    }
                    .frame(maxWidth: 430)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 100)
                }
            }
            .navigationBarHidden(true)
        }
        .onAppear {
            ensureDay()
            health.requestAuthorization()
            health.startDailySync {
                Task { await refreshActivity() }
            }
            Task { await refreshActivity() }
        }
        .onChange(of: selectedDate) { _, _ in
            ensureDay()
            Task { await refreshActivity() }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
            Task { await refreshActivity() }
        }
        .sheet(isPresented: $showMealFood) {
            if let log = try? Persistence.dayLog(for: selectedDate, in: modelContext) {
                AddFoodToMealSheet(
                    dayLog: log,
                    meal: activeMeal,
                    toast: $toast,
                    onDismiss: { showMealFood = false }
                )
            }
        }
        .sheet(isPresented: $showWorkout) {
            if let log = try? Persistence.dayLog(for: selectedDate, in: modelContext) {
                LogWorkoutSheet(dayLog: log, toast: $toast, onDismiss: { showWorkout = false })
            }
        }
    }

    private var headerBlock: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 3) {
                Text(greetingText)
                    .font(AppFont.sora(26, weight: .bold))
                    .foregroundStyle(AppColor.text)
                Text(Date().formatted(date: .complete, time: .omitted))
                    .font(AppFont.sora(13))
                    .foregroundStyle(AppColor.muted2)
            }
            Spacer()
            Text("🔥 \(CalendarHelpers.streakDays(dayLogs: dayLogs)) day streak")
                .font(AppFont.sora(12, weight: .semibold))
                .foregroundStyle(AppColor.accent)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(AppColor.accent.opacity(0.15))
                .clipShape(Capsule())
        }
        .padding(.top, 20)
        .padding(.bottom, 24)
    }

    private var greetingText: String {
        let h = Calendar.current.component(.hour, from: Date())
        let g: String
        if h < 12 { g = "Good morning" }
        else if h < 17 { g = "Good afternoon" }
        else { g = "Good evening" }
        let name = settings.userName.trimmingCharacters(in: .whitespaces)
        let suffix: String
        if h < 12 { suffix = " ☀️" }
        else if h < 17 { suffix = " 👋" }
        else { suffix = " 🌙" }
        if name.isEmpty { return g + suffix }
        return "\(g), \(name)" + suffix
    }

    private var dateNav: some View {
        HStack {
            Button {
                selectedDate = CalendarHelpers.addingDays(-1, to: selectedDate)
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppColor.text)
                    .frame(width: 32, height: 32)
                    .background(AppColor.card)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppColor.border))
            }
            Spacer()
            Text(navDateLabel)
                .font(AppFont.sora(14, weight: .semibold))
                .foregroundStyle(AppColor.muted2)
                .frame(minWidth: 120)
            Spacer()
            Button {
                selectedDate = CalendarHelpers.addingDays(1, to: selectedDate)
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppColor.text)
                    .frame(width: 32, height: 32)
                    .background(AppColor.card)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppColor.border))
            }
        }
        .padding(.bottom, 20)
    }

    private var navDateLabel: String {
        let today = CalendarHelpers.startOfDay(for: Date())
        let sel = CalendarHelpers.startOfDay(for: selectedDate)
        let diff = CalendarHelpers.calendar.dateComponents([.day], from: today, to: sel).day ?? 0
        if diff == 0 { return "Today" }
        if diff == -1 { return "Yesterday" }
        return sel.formatted(.dateTime.month(.abbreviated).day())
    }

    private var calorieHero: some View {
        HStack(alignment: .center, spacing: 20) {
            CalorieRingView(
                progress: ringProgress,
                centerCalories: foodCalories,
                overGoal: foodCalories > settings.calorieGoal
            )
            VStack(spacing: 0) {
                statRow("Goal", "\(settings.calorieGoal)")
                statRow("Food", "\(foodCalories)", valueColor: AppColor.accent)
                statRow("Exercise", "-\(exerciseCalories)", valueColor: AppColor.green)
                statRow("Remaining", "\(remainingCalories)", valueColor: remainingCalories < 0 ? AppColor.red : AppColor.green)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(24)
        .background(
            LinearGradient(colors: [Color(red: 26/255, green: 31/255, blue: 46/255), AppColor.card], startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(AppColor.border))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .padding(.bottom, 16)
    }

    private func statRow(_ label: String, _ value: String, valueColor: Color = AppColor.text) -> some View {
        HStack {
            Text(label)
                .font(AppFont.sora(12))
                .foregroundStyle(AppColor.muted2)
            Spacer()
            Text(value)
                .font(AppFont.mono(14, weight: .semibold))
                .foregroundStyle(valueColor)
        }
        .padding(.vertical, 6)
        .overlay(alignment: .bottom) {
            Rectangle().fill(AppColor.border).frame(height: 1)
        }
    }

    private var macroRow: some View {
        HStack(spacing: 10) {
            macroCell(title: "Protein", value: proteinT, goal: settings.proteinGoal, color: AppColor.blue)
            macroCell(title: "Carbs", value: carbsT, goal: settings.carbsGoal, color: AppColor.purple)
            macroCell(title: "Fat", value: fatT, goal: settings.fatGoal, color: AppColor.fatMacro)
        }
        .padding(.bottom, 16)
    }

    private func macroCell(title: String, value: Int, goal: Int, color: Color) -> some View {
        let pct = min(Double(value) / Double(max(goal, 1)) * 100, 100)
        return VStack(spacing: 4) {
            Text("\(value)g")
                .font(AppFont.mono(18, weight: .bold))
                .foregroundStyle(color)
            Text(title.uppercased())
                .font(AppFont.sora(10))
                .foregroundStyle(AppColor.muted2)
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(AppColor.border).frame(height: 3)
                    Capsule().fill(color).frame(width: g.size.width * CGFloat(pct / 100), height: 3)
                }
            }
            .frame(height: 3)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .padding(.horizontal, 10)
        .background(AppColor.card)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColor.border))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var activityBlock: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Activity")
                .font(AppFont.sora(12, weight: .semibold))
                .foregroundStyle(AppColor.muted)
                .textCase(.uppercase)
                .tracking(1)
            HStack(spacing: 10) {
                workoutTile(icon: "👟", value: formatInt(activity.steps), unit: "steps")
                workoutTile(icon: "🔥", value: "\(activity.activeEnergyKcal)", unit: "kcal burned")
                workoutTile(icon: "⏱", value: "\(activity.exerciseMinutes)", unit: "minutes")
            }
            if !health.isHealthDataAvailable {
                Text("Health data isn’t available on this device.")
                    .font(AppFont.sora(12))
                    .foregroundStyle(AppColor.muted)
            } else {
                HStack(spacing: 6) {
                    Image(systemName: health.authorizationDenied ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                        .font(.system(size: 12, weight: .semibold))
                    Text(healthLine)
                        .font(AppFont.sora(12))
                }
                .foregroundStyle(health.authorizationDenied ? AppColor.red : AppColor.muted)
            }
        }
        .padding(.bottom, 16)
    }

    private var healthLine: String {
        if health.authorizationDenied {
            return "Apple Health access is off. Enable it in Settings to sync Apple Watch data."
        }
        if let error = health.lastSyncError {
            return "Apple Health sync needs attention: \(error)"
        }
        if let sync = health.lastSyncDate {
            return "Apple Health synced \(sync.formatted(date: .omitted, time: .shortened))"
        }
        return "Apple Health sync is ready for Apple Watch activity."
    }

    private func workoutTile(icon: String, value: String, unit: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(icon).font(.system(size: 20))
            Text(value)
                .font(AppFont.mono(20, weight: .bold))
                .foregroundStyle(AppColor.text)
            Text(unit)
                .font(AppFont.sora(11))
                .foregroundStyle(AppColor.muted2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(AppColor.card2)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColor.border))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var logWorkoutButton: some View {
        Button {
            ensureDay()
            showWorkout = true
        } label: {
            Text("+ Log Workout / Activity")
                .font(AppFont.sora(13))
                .foregroundStyle(AppColor.muted2)
                .frame(maxWidth: .infinity)
                .padding(10)
                .background(AppColor.card2)
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [6])))
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .padding(.bottom, 16)
    }

    private var mealsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Meals")
                .font(AppFont.sora(12, weight: .semibold))
                .foregroundStyle(AppColor.muted)
                .textCase(.uppercase)
                .tracking(1)
            ForEach(MealKind.allCases) { meal in
                MealSectionView(
                    meal: meal,
                    entries: activeLog?.mealEntries.filter { $0.mealKind == meal } ?? [],
                    onAdd: {
                        activeMeal = meal
                        ensureDay()
                        showMealFood = true
                    },
                    onDelete: { entry in
                        modelContext.delete(entry)
                        try? modelContext.save()
                    }
                )
            }
        }
    }

    private func ensureDay() {
        _ = try? Persistence.dayLog(for: selectedDate, in: modelContext)
    }

    private func refreshActivity() async {
        do {
            let a = try await health.fetchActivity(for: selectedDate)
            activity = a
        } catch {
            activity = ActivitySummary(steps: 0, activeEnergyKcal: 0, exerciseMinutes: 0)
        }
    }

    private func formatInt(_ n: Int) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        return f.string(from: NSNumber(value: n)) ?? "\(n)"
    }
}
