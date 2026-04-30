import SwiftData
import SwiftUI

struct FoodLibraryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \CustomFood.name) private var foods: [CustomFood]
    @Binding var toast: String?
    @State private var showCreate = false

    var body: some View {
        NavigationStack {
            ZStack {
                AppColor.bg.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Food Library")
                                .font(AppFont.sora(26, weight: .bold))
                            Text("Your custom foods")
                                .font(AppFont.sora(13))
                                .foregroundStyle(AppColor.muted2)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 20)
                        .padding(.bottom, 16)

                        Button {
                            showCreate = true
                        } label: {
                            Text("+ Create Custom Food")
                                .font(AppFont.sora(16, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(14)
                                .background(AppColor.accent)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .padding(.bottom, 16)

                        if foods.isEmpty {
                            VStack(spacing: 10) {
                                Text("🍱").font(.system(size: 40))
                                Text("No custom foods yet.\nCreate your first one above!")
                                    .font(AppFont.sora(14))
                                    .foregroundStyle(AppColor.muted2)
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 30)
                        } else {
                            ForEach(foods, id: \.persistentModelID) { food in
                                foodCard(food)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 100)
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showCreate) {
                CreateCustomFoodSheet(toast: $toast, onDismiss: { showCreate = false })
            }
        }
    }

    private func foodCard(_ food: CustomFood) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(food.name)
                    .font(AppFont.sora(15, weight: .semibold))
                Text("\(food.servingLabel) · P:\(Int(food.protein))g C:\(Int(food.carbs))g F:\(Int(food.fat))g")
                    .font(AppFont.sora(12))
                    .foregroundStyle(AppColor.muted2)
            }
            Spacer()
            Text("\(food.calories)")
                .font(AppFont.mono(15, weight: .bold))
                .foregroundStyle(AppColor.accent)
            Button {
                deleteFood(food)
            } label: {
                Text("✕").foregroundStyle(AppColor.muted)
            }
        }
        .padding(16)
        .background(AppColor.card)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppColor.border))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.bottom, 8)
    }

    private func deleteFood(_ food: CustomFood) {
        modelContext.delete(food)
        try? modelContext.save()
        toast = "Deleted \"\(food.name)\""
    }
}

struct CreateCustomFoodSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Binding var toast: String?
    var onDismiss: () -> Void

    @State private var name = ""
    @State private var calText = ""
    @State private var serving = ""
    @State private var pText = ""
    @State private var cText = ""
    @State private var fText = ""

    var body: some View {
        NavigationStack {
            ZStack {
                AppColor.bg.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        field("Food Name", $name, placeholder: "e.g. My Protein Shake")
                        HStack(spacing: 10) {
                            numField("Calories", $calText)
                            field("Serving Size", $serving, placeholder: "1 scoop")
                        }
                        HStack(spacing: 10) {
                            numField("Protein (g)", $pText)
                            numField("Carbs (g)", $cText)
                            numField("Fat (g)", $fText)
                        }
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Create Custom Food")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { onDismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save Food") { save() }
                        .tint(AppColor.accent)
                }
            }
        }
    }

    private func field(_ label: String, _ text: Binding<String>, placeholder: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label.uppercased())
                .font(AppFont.sora(12, weight: .medium))
                .foregroundStyle(AppColor.muted2)
            TextField(placeholder, text: text)
                .padding(12)
                .background(AppColor.card2)
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppColor.border))
                .foregroundStyle(AppColor.text)
                .font(AppFont.sora(15))
        }
    }

    private func numField(_ label: String, _ text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label.uppercased())
                .font(AppFont.sora(12, weight: .medium))
                .foregroundStyle(AppColor.muted2)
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

    private func save() {
        let n = name.trimmingCharacters(in: .whitespaces)
        let cal = Int(calText) ?? 0
        guard !n.isEmpty, cal > 0 else {
            toast = "Please fill name and calories"
            return
        }
        let food = CustomFood(
            name: n,
            calories: cal,
            servingLabel: serving.isEmpty ? "1 serving" : serving,
            protein: Double(pText) ?? 0,
            carbs: Double(cText) ?? 0,
            fat: Double(fText) ?? 0
        )
        modelContext.insert(food)
        try? modelContext.save()
        toast = "\"\(n)\" saved to library!"
        onDismiss()
    }
}
