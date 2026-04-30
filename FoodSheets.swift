import SwiftData
import SwiftUI

struct AddFoodToMealSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \CustomFood.createdAt, order: .reverse) private var library: [CustomFood]

    var dayLog: DayLog
    let meal: MealKind
    @Binding var toast: String?
    var onDismiss: () -> Void

    @State private var name = ""
    @State private var caloriesText = ""
    @State private var servingsText = "1"
    @State private var proteinText = ""
    @State private var carbsText = ""
    @State private var fatText = ""

    var body: some View {
        NavigationStack {
            ZStack {
                AppColor.bg.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Food Name")
                                .font(AppFont.sora(12, weight: .medium))
                                .foregroundStyle(AppColor.muted2)
                                .textCase(.uppercase)
                            TextField("e.g. Grilled Chicken", text: $name)
                                .padding(12)
                                .background(AppColor.card2)
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppColor.border))
                                .foregroundStyle(AppColor.text)
                                .font(AppFont.sora(15))
                        }
                        HStack(spacing: 10) {
                            numField("Calories", $caloriesText)
                            numField("Servings", $servingsText)
                        }
                        HStack(spacing: 10) {
                            numField("Protein (g)", $proteinText)
                            numField("Carbs (g)", $carbsText)
                            numField("Fat (g)", $fatText)
                        }

                        if !library.isEmpty {
                            Text("Quick Pick from Library")
                                .font(AppFont.sora(12, weight: .medium))
                                .foregroundStyle(AppColor.muted2)
                                .padding(.top, 6)
                            ForEach(library, id: \.persistentModelID) { food in
                                Button {
                                    applyFood(food)
                                } label: {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(food.name).font(AppFont.sora(14, weight: .semibold)).foregroundStyle(AppColor.text)
                                            Text("\(food.calories) kcal / \(food.servingLabel)")
                                                .font(AppFont.sora(12))
                                                .foregroundStyle(AppColor.muted2)
                                        }
                                        Spacer()
                                    }
                                    .padding(10)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(AppColor.card2)
                                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColor.border))
                                }
                            }
                        }
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Log Food")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { onDismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add to Log") { logFood() }
                        .tint(AppColor.accent)
                }
            }
        }
    }

    private func numField(_ label: String, _ text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(AppFont.sora(12, weight: .medium))
                .foregroundStyle(AppColor.muted2)
                .textCase(.uppercase)
            TextField("0", text: text)
                .keyboardType(.decimalPad)
                .padding(12)
                .background(AppColor.card2)
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppColor.border))
                .foregroundStyle(AppColor.text)
                .font(AppFont.sora(15))
        }
        .frame(maxWidth: .infinity)
    }

    private func applyFood(_ food: CustomFood) {
        name = food.name
        caloriesText = String(food.calories)
        proteinText = String(format: "%.0f", food.protein)
        carbsText = String(format: "%.0f", food.carbs)
        fatText = String(format: "%.0f", food.fat)
    }

    private func logFood() {
        let n = name.trimmingCharacters(in: .whitespaces)
        let cal = Double(caloriesText) ?? 0
        let serv = Double(servingsText) ?? 1
        let p = Double(proteinText) ?? 0
        let c = Double(carbsText) ?? 0
        let f = Double(fatText) ?? 0
        guard !n.isEmpty, cal > 0 else {
            toast = "Please fill name and calories"
            return
        }
        let entry = MealEntry(
            mealKind: meal,
            foodName: n,
            calories: Int(round(cal * serv)),
            servings: serv,
            protein: Int(round(p * serv)),
            carbs: Int(round(c * serv)),
            fat: Int(round(f * serv)),
            dayLog: dayLog
        )
        modelContext.insert(entry)
        try? modelContext.save()
        toast = "Added \(n) to \(meal.displayName)"
        onDismiss()
    }
}

struct LogWorkoutSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var dayLog: DayLog
    @Binding var toast: String?
    var onDismiss: () -> Void

    @State private var type = "Running"
    @State private var durationText = ""
    @State private var caloriesText = ""
    @State private var stepsText = ""

    private let types = ["Running", "Walking", "Cycling", "Swimming", "Gym / Weight Training", "Yoga", "Other"]

    var body: some View {
        NavigationStack {
            ZStack {
                AppColor.bg.ignoresSafeArea()
                Form {
                    Picker("Activity Type", selection: $type) {
                        ForEach(types, id: \.self) { t in
                            Text(t).tag(t)
                        }
                    }
                    .listRowBackground(AppColor.card2)
                    TextField("Duration (min)", text: $durationText)
                        .keyboardType(.numberPad)
                        .listRowBackground(AppColor.card2)
                    TextField("Calories Burned", text: $caloriesText)
                        .keyboardType(.numberPad)
                        .listRowBackground(AppColor.card2)
                    TextField("Steps (optional)", text: $stepsText)
                        .keyboardType(.numberPad)
                        .listRowBackground(AppColor.card2)
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Log Activity")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { onDismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .tint(AppColor.accent)
                }
            }
        }
    }

    private func save() {
        let dur = Int(durationText) ?? 0
        let cal = Int(caloriesText) ?? 0
        let steps = Int(stepsText) ?? 0
        guard dur > 0 || cal > 0 else {
            toast = "Add duration or calories"
            return
        }
        dayLog.workoutType = type
        dayLog.workoutDurationMin = dur
        dayLog.workoutCalories = cal
        dayLog.workoutSteps = steps
        try? modelContext.save()
        toast = "\(type) logged!"
        onDismiss()
    }
}
