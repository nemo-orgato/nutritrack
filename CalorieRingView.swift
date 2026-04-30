import SwiftUI

struct CalorieRingView: View {
    var progress: CGFloat
    var centerCalories: Int
    var overGoal: Bool

    private let lineWidth: CGFloat = 8
    private let radius: CGFloat = 46

    var body: some View {
        ZStack {
            Circle()
                .stroke(AppColor.border, lineWidth: lineWidth)
                .frame(width: (radius + lineWidth / 2) * 2, height: (radius + lineWidth / 2) * 2)

            Circle()
                .trim(from: 0, to: min(progress, 1))
                .stroke(
                    overGoal ? AppColor.red : AppColor.accent,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .frame(width: (radius + lineWidth / 2) * 2, height: (radius + lineWidth / 2) * 2)

            VStack(spacing: 2) {
                Text("\(centerCalories)")
                    .font(AppFont.mono(22, weight: .bold))
                    .foregroundStyle(AppColor.text)
                Text("eaten")
                    .font(AppFont.mono(10))
                    .foregroundStyle(AppColor.muted2)
            }
        }
        .frame(width: 110, height: 110)
    }
}
