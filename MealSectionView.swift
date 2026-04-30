import SwiftUI

struct MealSectionView: View {
    let meal: MealKind
    let entries: [MealEntry]
    var onAdd: () -> Void
    var onDelete: (MealEntry) -> Void

    @State private var isOpen = true

    private var mealCals: Int {
        entries.reduce(0) { $0 + $1.calories }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.3)) { isOpen.toggle() }
            } label: {
                HStack {
                    Text(meal.displayName)
                        .font(AppFont.sora(14, weight: .semibold))
                        .foregroundStyle(AppColor.text)
                    Spacer()
                    Text("\(mealCals) kcal")
                        .font(AppFont.mono(13))
                        .foregroundStyle(AppColor.muted2)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
            }
            if isOpen {
                VStack(alignment: .leading, spacing: 0) {
                    if entries.isEmpty {
                        Text("Nothing logged yet")
                            .font(AppFont.sora(13))
                            .foregroundStyle(AppColor.muted)
                            .padding(.bottom, 8)
                    } else {
                        ForEach(entries, id: \.persistentModelID) { entry in
                            foodRow(entry)
                        }
                    }
                    Button(action: onAdd) {
                        Text("+ Add Food")
                            .font(AppFont.sora(13))
                            .foregroundStyle(AppColor.muted2)
                            .frame(maxWidth: .infinity)
                            .padding(10)
                            .background(AppColor.card2)
                            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [6])))
                    }
                    .padding(.top, 8)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
            }
        }
        .background(AppColor.card)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppColor.border))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func foodRow(_ entry: MealEntry) -> some View {
        HStack(alignment: .center, spacing: 12) {
            Circle()
                .fill(AppColor.accent)
                .frame(width: 8, height: 8)
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.foodName)
                    .font(AppFont.sora(14, weight: .medium))
                Text(detailString(entry))
                    .font(AppFont.sora(11))
                    .foregroundStyle(AppColor.muted2)
            }
            Spacer()
            Text("\(entry.calories)")
                .font(AppFont.mono(14, weight: .semibold))
                .foregroundStyle(AppColor.accent)
            Button {
                onDelete(entry)
            } label: {
                Text("✕")
                    .font(.system(size: 16))
                    .foregroundStyle(AppColor.muted)
            }
        }
        .padding(.vertical, 12)
        .overlay(alignment: .bottom) { Rectangle().fill(AppColor.border).frame(height: 1) }
    }

    private func detailString(_ entry: MealEntry) -> String {
        var parts: [String] = []
        if entry.servings != 1 {
            parts.append(String(format: "%.1fx", entry.servings))
        }
        parts.append("P:\(entry.protein)g C:\(entry.carbs)g F:\(entry.fat)g")
        return parts.joined(separator: " · ")
    }
}
