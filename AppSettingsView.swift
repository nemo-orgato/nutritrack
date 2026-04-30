import SwiftData
import SwiftUI

struct AppSettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Binding var toast: String?
    @StateObject private var health = HealthKitManager()

    @State private var showCalorieGoal = false
    @State private var showMacroGoal = false
    @State private var showProfile = false

    private var settings: UserSettings {
        (try? Persistence.ensureSettings(in: modelContext)) ?? UserSettings()
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppColor.bg.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Settings")
                                .font(AppFont.sora(26, weight: .bold))
                            Text("Customize your goals")
                                .font(AppFont.sora(13))
                                .foregroundStyle(AppColor.muted2)
                        }
                        .padding(.top, 20)
                        .padding(.bottom, 20)

                        sectionTitle("Daily Goals")
                        VStack(spacing: 0) {
                            settingsRow("Calorie Goal") {
                                Text("\(settings.calorieGoal)")
                                    .font(AppFont.mono(14))
                                    .foregroundStyle(AppColor.muted2)
                                Image(systemName: "chevron.right").foregroundStyle(AppColor.muted)
                            }
                            .onTapGesture { showCalorieGoal = true }

                            settingsRow("Macro Goals") {
                                Text("Protein / Carbs / Fat")
                                    .font(AppFont.mono(14))
                                    .foregroundStyle(AppColor.muted2)
                                Image(systemName: "chevron.right").foregroundStyle(AppColor.muted)
                            }
                            .onTapGesture { showMacroGoal = true }
                        }
                        .padding(.horizontal, 16)
                        .background(AppColor.card)
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppColor.border))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .padding(.bottom, 20)

                        sectionTitle("Profile")
                        VStack(spacing: 0) {
                            settingsRow("Name") {
                                Text(settings.userName.isEmpty ? "Not set" : settings.userName)
                                    .font(AppFont.mono(14))
                                    .foregroundStyle(AppColor.muted2)
                                Image(systemName: "chevron.right").foregroundStyle(AppColor.muted)
                            }
                            .onTapGesture { showProfile = true }

                            settingsRow("Height") {
                                Text(settings.heightCm.map { String(format: "%.0f", $0) } ?? "--")
                                    .font(AppFont.mono(14))
                                    .foregroundStyle(AppColor.muted2)
                                Text("cm")
                                    .font(AppFont.mono(14))
                                    .foregroundStyle(AppColor.muted2)
                                Image(systemName: "chevron.right").foregroundStyle(AppColor.muted)
                            }
                            .onTapGesture { showProfile = true }
                        }
                        .padding(.horizontal, 16)
                        .background(AppColor.card)
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppColor.border))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .padding(.bottom, 20)

                        sectionTitle("App")
                        VStack(spacing: 0) {
                            HStack {
                                Text("Weight Unit")
                                    .font(AppFont.sora(14, weight: .medium))
                                Spacer()
                                Text(settings.weightUnitIsKg ? "kg" : "lbs")
                                    .font(AppFont.mono(14))
                                    .foregroundStyle(AppColor.muted2)
                                Toggle("", isOn: Binding(
                                    get: { settings.weightUnitIsKg },
                                    set: { v in
                                        settings.weightUnitIsKg = v
                                        try? modelContext.save()
                                    }
                                ))
                                .tint(AppColor.accent)
                                .labelsHidden()
                            }
                            .padding(.vertical, 14)

                            Rectangle().fill(AppColor.border).frame(height: 1)

                            HStack {
                                Text("Sync weight to Apple Health")
                                    .font(AppFont.sora(14, weight: .medium))
                                Spacer()
                                Toggle("", isOn: Binding(
                                    get: { settings.syncWeightToHealth },
                                    set: { v in
                                        settings.syncWeightToHealth = v
                                        try? modelContext.save()
                                    }
                                ))
                                .tint(AppColor.accent)
                                .labelsHidden()
                            }
                            .padding(.vertical, 14)

                            Rectangle().fill(AppColor.border).frame(height: 1)

                            Button {
                                syncLatestWeightFromHealth()
                            } label: {
                                HStack {
                                    Text("Import latest Apple Health weight")
                                        .font(AppFont.sora(14, weight: .medium))
                                        .foregroundStyle(AppColor.text)
                                    Spacer()
                                    Image(systemName: "arrow.down.circle")
                                        .foregroundStyle(AppColor.muted)
                                }
                                .padding(.vertical, 14)
                            }

                            Rectangle().fill(AppColor.border).frame(height: 1)

                            Button {
                                resetAll()
                            } label: {
                                HStack {
                                    Text("Reset All Data")
                                        .font(AppFont.sora(14, weight: .medium))
                                        .foregroundStyle(AppColor.red)
                                    Spacer()
                                    Image(systemName: "chevron.right").foregroundStyle(AppColor.muted)
                                }
                                .padding(.vertical, 14)
                            }
                        }
                        .padding(.horizontal, 16)
                        .background(AppColor.card)
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppColor.border))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .padding(.bottom, 30)

                        Text("NutriTrack v1.0 • Built for you")
                            .font(AppFont.sora(12))
                            .foregroundStyle(AppColor.muted)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 10)
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 100)
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showCalorieGoal) {
                CalorieGoalSheet(settings: settings, toast: $toast, onDismiss: { showCalorieGoal = false })
            }
            .sheet(isPresented: $showMacroGoal) {
                MacroGoalSheet(settings: settings, toast: $toast, onDismiss: { showMacroGoal = false })
            }
            .sheet(isPresented: $showProfile) {
                ProfileSheet(settings: settings, toast: $toast, onDismiss: { showProfile = false })
            }
        }
    }

    private func syncLatestWeightFromHealth() {
        health.requestAuthorization()
        Task {
            do {
                guard let latest = try await health.fetchLatestBodyMass() else {
                    toast = "No Apple Health weight found"
                    return
                }
                _ = try Persistence.upsertWeight(for: latest.date, kg: latest.kg, note: "Imported from Apple Health", in: modelContext)
                try modelContext.save()
                toast = "Imported latest Apple Health weight"
            } catch {
                toast = "Apple Health import failed"
            }
        }
    }

    private func sectionTitle(_ t: String) -> some View {
        Text(t.uppercased())
            .font(AppFont.sora(12, weight: .semibold))
            .foregroundStyle(AppColor.muted)
            .tracking(1)
            .padding(.bottom, 10)
    }

    private func settingsRow<Content: View>(_ label: String, @ViewBuilder trailing: () -> Content) -> some View {
        HStack {
            Text(label)
                .font(AppFont.sora(14, weight: .medium))
            Spacer()
            trailing()
        }
        .padding(.vertical, 14)
        .overlay(alignment: .bottom) { Rectangle().fill(AppColor.border).frame(height: 1) }
    }

    private func resetAll() {
        do {
            try deleteAll(CustomFood.self)
            try deleteAll(WeightEntry.self)
            try deleteAll(DayLog.self)
            try deleteAll(UserSettings.self)
            try modelContext.save()
            _ = try Persistence.ensureSettings(in: modelContext)
            try modelContext.save()
            toast = "All data cleared"
        } catch {
            toast = "Reset failed"
        }
    }

    private func deleteAll<T: PersistentModel>(_ type: T.Type) throws {
        let d = FetchDescriptor<T>()
        let items = try modelContext.fetch(d)
        items.forEach { modelContext.delete($0) }
    }
}

struct CalorieGoalSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var settings: UserSettings
    @Binding var toast: String?
    var onDismiss: () -> Void

    @State private var goalText = ""

    var body: some View {
        NavigationStack {
            ZStack {
                AppColor.bg.ignoresSafeArea()
                VStack(spacing: 14) {
                    Text("Daily Calories")
                        .font(AppFont.sora(12, weight: .medium))
                        .foregroundStyle(AppColor.muted2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    TextField("2000", text: $goalText)
                        .keyboardType(.numberPad)
                        .padding(12)
                        .background(AppColor.card2)
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppColor.border))
                        .font(AppFont.sora(15))
                    HStack(spacing: 10) {
                        quickBtn(1500)
                        quickBtn(1800)
                        quickBtn(2000)
                        quickBtn(2500)
                    }
                    Spacer()
                }
                .padding(20)
            }
            .onAppear { goalText = String(settings.calorieGoal) }
            .navigationTitle("Set Calorie Goal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { onDismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save Goal") { save() }
                        .tint(AppColor.accent)
                }
            }
        }
    }

    private func quickBtn(_ v: Int) -> some View {
        Button {
            goalText = String(v)
        } label: {
            Text("\(v)")
                .font(AppFont.sora(15, weight: .medium))
                .frame(maxWidth: .infinity)
                .padding(13)
                .background(AppColor.card2)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColor.border))
        }
        .foregroundStyle(AppColor.text)
    }

    private func save() {
        let v = Int(goalText) ?? 0
        guard v > 0 else { return }
        settings.calorieGoal = v
        try? modelContext.save()
        toast = "Goal set to \(v) kcal"
        onDismiss()
    }
}

struct MacroGoalSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var settings: UserSettings
    @Binding var toast: String?
    var onDismiss: () -> Void

    @State private var p = ""
    @State private var c = ""
    @State private var f = ""

    var body: some View {
        NavigationStack {
            ZStack {
                AppColor.bg.ignoresSafeArea()
                HStack(spacing: 10) {
                    numBlock("Protein (g)", $p)
                    numBlock("Carbs (g)", $c)
                    numBlock("Fat (g)", $f)
                }
                .padding(20)
            }
            .onAppear {
                p = String(settings.proteinGoal)
                c = String(settings.carbsGoal)
                f = String(settings.fatGoal)
            }
            .navigationTitle("Set Macro Goals")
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

    private func numBlock(_ title: String, _ text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased())
                .font(AppFont.sora(12, weight: .medium))
                .foregroundStyle(AppColor.muted2)
            TextField("0", text: text)
                .keyboardType(.numberPad)
                .padding(12)
                .background(AppColor.card2)
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppColor.border))
                .font(AppFont.sora(15))
        }
        .frame(maxWidth: .infinity)
    }

    private func save() {
        settings.proteinGoal = Int(p) ?? 150
        settings.carbsGoal = Int(c) ?? 200
        settings.fatGoal = Int(f) ?? 65
        try? modelContext.save()
        toast = "Macro goals saved!"
        onDismiss()
    }
}

struct ProfileSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var settings: UserSettings
    @Binding var toast: String?
    var onDismiss: () -> Void

    @State private var name = ""
    @State private var height = ""

    var body: some View {
        NavigationStack {
            ZStack {
                AppColor.bg.ignoresSafeArea()
                VStack(spacing: 14) {
                    field("Your Name", $name, placeholder: "e.g. Alex")
                    field("Height (cm)", $height, placeholder: "175", decimalPad: true)
                    Spacer()
                }
                .padding(20)
            }
            .onAppear {
                name = settings.userName
                height = settings.heightCm.map { String(format: "%.0f", $0) } ?? ""
            }
            .navigationTitle("Profile")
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

    private func field(_ title: String, _ text: Binding<String>, placeholder: String, decimalPad: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased())
                .font(AppFont.sora(12, weight: .medium))
                .foregroundStyle(AppColor.muted2)
            TextField(placeholder, text: text)
                .keyboardType(decimalPad ? .decimalPad : .default)
                .padding(12)
                .background(AppColor.card2)
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppColor.border))
                .font(AppFont.sora(15))
        }
    }

    private func save() {
        settings.userName = name.trimmingCharacters(in: .whitespaces)
        settings.heightCm = Double(height)
        try? modelContext.save()
        toast = "Profile saved!"
        onDismiss()
    }
}
