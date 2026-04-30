import Charts
import SwiftData
import SwiftUI

struct WeightView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \WeightEntry.dayStart, order: .forward) private var weights: [WeightEntry]
    @ObservedObject var health: HealthKitManager
    @Binding var toast: String?

    @State private var showLog = false

    private var settings: UserSettings {
        (try? Persistence.ensureSettings(in: modelContext)) ?? UserSettings()
    }

    private var todayKey: Date {
        CalendarHelpers.startOfDay(for: Date())
    }

    private var todayEntry: WeightEntry? {
        weights.first { CalendarHelpers.isSameDay($0.dayStart, todayKey) }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppColor.bg.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Weight")
                                .font(AppFont.sora(26, weight: .bold))
                            Text("Daily tracking")
                                .font(AppFont.sora(13))
                                .foregroundStyle(AppColor.muted2)
                        }
                        .padding(.top, 20)
                        .padding(.bottom, 12)

                        todayCard
                        chartCard
                        historyHeader
                        historyCard
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 100)
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showLog) {
                LogWeightSheet(health: health, toast: $toast, onDismiss: { showLog = false })
            }
        }
    }

    private var todayCard: some View {
        VStack(spacing: 8) {
            Text("TODAY")
                .font(AppFont.sora(13))
                .foregroundStyle(AppColor.muted2)
            if let e = todayEntry {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(displayWeight(e.kgValue))
                        .font(AppFont.mono(64, weight: .bold))
                        .foregroundStyle(AppColor.accent)
                    Text(settings.weightUnitIsKg ? "kg" : "lbs")
                        .font(AppFont.sora(22))
                        .foregroundStyle(AppColor.muted2)
                }
                Text(changeLine(from: e))
                    .font(AppFont.sora(14, weight: .semibold))
                    .foregroundStyle(changeColor(from: e))
            } else {
                Text("--")
                    .font(AppFont.mono(64, weight: .bold))
                    .foregroundStyle(AppColor.accent)
                Text("Tap to log today's weight")
                    .font(AppFont.sora(14))
                    .foregroundStyle(AppColor.muted2)
            }
            Button {
                showLog = true
            } label: {
                Text("Log Weight")
                    .font(AppFont.sora(16, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 32)
                    .padding(.vertical, 12)
                    .background(AppColor.accent)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .padding(.top, 10)
        }
        .frame(maxWidth: .infinity)
        .padding(28)
        .background(AppColor.card)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppColor.border))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.bottom, 12)
    }

    private func displayWeight(_ kg: Double) -> String {
        let v = settings.weightUnitIsKg ? kg : kg * 2.2046226218
        return String(format: "%.1f", v)
    }

    private func previousEntry(before date: Date) -> WeightEntry? {
        weights.filter { $0.dayStart < date }.max(by: { $0.dayStart < $1.dayStart })
    }

    private func changeLine(from entry: WeightEntry) -> String {
        guard let prev = previousEntry(before: entry.dayStart) else {
            return "No previous data"
        }
        let diffKg = entry.kgValue - prev.kgValue
        let diff = settings.weightUnitIsKg ? diffKg : diffKg * 2.2046226218
        let u = settings.weightUnitIsKg ? "kg" : "lbs"
        let sign = diff >= 0 ? "▲ +" : "▼ "
        return "\(sign)\(String(format: "%.1f", abs(diff))) \(u) from last entry"
    }

    private func changeColor(from entry: WeightEntry) -> Color {
        guard let prev = previousEntry(before: entry.dayStart) else {
            return AppColor.muted2
        }
        let diff = entry.kgValue - prev.kgValue
        return diff > 0 ? AppColor.red : AppColor.green
    }

    private var chartCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Last 7 Days")
                .font(AppFont.sora(13, weight: .semibold))
                .foregroundStyle(AppColor.muted2)
            let pts = last7PointsWithData()
            if pts.count >= 2 {
                Chart(pts) { p in
                    LineMark(
                        x: .value("Day", p.label),
                        y: .value("kg", p.kg)
                    )
                    .foregroundStyle(AppColor.accent)
                    .interpolationMethod(.catmullRom)
                    AreaMark(
                        x: .value("Day", p.label),
                        y: .value("kg", p.kg)
                    )
                    .foregroundStyle(
                        LinearGradient(colors: [AppColor.accent.opacity(0.35), AppColor.accent.opacity(0)], startPoint: .top, endPoint: .bottom)
                    )
                    .interpolationMethod(.catmullRom)
                }
                .chartYAxis(.hidden)
                .chartXAxis {
                    AxisMarks { _ in
                        AxisValueLabel()
                            .font(AppFont.mono(10))
                            .foregroundStyle(AppColor.muted)
                    }
                }
                .frame(height: 80)
                HStack {
                    ForEach(Array(pts.enumerated()), id: \.offset) { _, p in
                        Text(p.label)
                            .font(AppFont.mono(10))
                            .foregroundStyle(AppColor.muted)
                            .frame(maxWidth: .infinity)
                    }
                }
            } else {
                Text("Log weight to see chart")
                    .font(AppFont.sora(12))
                    .foregroundStyle(AppColor.muted)
                    .frame(maxWidth: .infinity, minHeight: 80)
            }
        }
        .padding(16)
        .background(AppColor.card)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppColor.border))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.bottom, 12)
    }

    private struct ChartPoint: Identifiable {
        var id: String { label + String(kg) }
        let label: String
        let kg: Double
    }

    private func last7PointsWithData() -> [ChartPoint] {
        var out: [ChartPoint] = []
        for i in (0 ..< 7).reversed() {
            let d = CalendarHelpers.calendar.date(byAdding: .day, value: -i, to: todayKey) ?? todayKey
            let label = d.formatted(.dateTime.weekday(.abbreviated))
            if let w = weights.first(where: { CalendarHelpers.isSameDay($0.dayStart, d) }) {
                out.append(ChartPoint(label: label, kg: w.kgValue))
            }
        }
        return out
    }

    private var historyHeader: some View {
        Text("History")
            .font(AppFont.sora(12, weight: .semibold))
            .foregroundStyle(AppColor.muted)
            .textCase(.uppercase)
            .tracking(1)
            .padding(.top, 8)
            .padding(.bottom, 10)
    }

    private var historyCard: some View {
        Group {
            if weights.isEmpty {
                VStack(spacing: 10) {
                    Text("⚖️").font(.system(size: 40))
                    Text("No weight logged yet")
                        .font(AppFont.sora(14))
                        .foregroundStyle(AppColor.muted2)
                }
                .frame(maxWidth: .infinity)
                .padding(30)
                .background(AppColor.card)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppColor.border))
                .clipShape(RoundedRectangle(cornerRadius: 16))
            } else {
                VStack(spacing: 0) {
                    ForEach(sortedHistory(), id: \.persistentModelID) { e in
                        historyRow(e)
                    }
                }
                .background(AppColor.card)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppColor.border))
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
        }
    }

    private func sortedHistory() -> [WeightEntry] {
        weights.sorted { $0.dayStart > $1.dayStart }.prefix(14).map { $0 }
    }

    private func historyRow(_ e: WeightEntry) -> some View {
        HStack {
            Circle().fill(AppColor.blue).frame(width: 8, height: 8)
            VStack(alignment: .leading, spacing: 2) {
                Text(e.dayStart.formatted(date: .abbreviated, time: .omitted))
                    .font(AppFont.sora(14, weight: .medium))
                if let n = e.note, !n.isEmpty {
                    Text(n).font(AppFont.sora(11)).foregroundStyle(AppColor.muted2)
                }
            }
            Spacer()
            Text("\(displayWeight(e.kgValue)) \(settings.weightUnitIsKg ? "kg" : "lbs")")
                .font(AppFont.mono(14, weight: .semibold))
                .foregroundStyle(AppColor.blue)
            Button {
                modelContext.delete(e)
                try? modelContext.save()
                toast = "Entry deleted"
            } label: {
                Text("✕").foregroundStyle(AppColor.muted)
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .overlay(alignment: .bottom) { Rectangle().fill(AppColor.border).frame(height: 1) }
    }
}

struct LogWeightSheet: View {
    @Environment(\.modelContext) private var modelContext
    var health: HealthKitManager
    @Binding var toast: String?
    var onDismiss: () -> Void

    @State private var weightText = ""
    @State private var note = ""

    private var settings: UserSettings {
        (try? Persistence.ensureSettings(in: modelContext)) ?? UserSettings()
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppColor.bg.ignoresSafeArea()
                VStack(alignment: .leading, spacing: 14) {
                    Text(settings.weightUnitIsKg ? "Weight (kg)" : "Weight (lbs)")
                        .font(AppFont.sora(12, weight: .medium))
                        .foregroundStyle(AppColor.muted2)
                    TextField("70.5", text: $weightText)
                        .keyboardType(.decimalPad)
                        .padding(12)
                        .background(AppColor.card2)
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppColor.border))
                        .font(AppFont.sora(15))
                    Text("Note (optional)")
                        .font(AppFont.sora(12, weight: .medium))
                        .foregroundStyle(AppColor.muted2)
                    TextField("e.g. Morning", text: $note)
                        .padding(12)
                        .background(AppColor.card2)
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppColor.border))
                        .font(AppFont.sora(15))
                    Spacer()
                }
                .padding(20)
            }
            .navigationTitle("Log Weight")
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
        let v = Double(weightText) ?? 0
        guard v > 0 else {
            toast = "Enter a weight"
            return
        }
        let kg = settings.weightUnitIsKg ? v : v / 2.2046226218
        do {
            _ = try Persistence.upsertWeight(for: Date(), kg: kg, note: note.isEmpty ? nil : note, in: modelContext)
            try modelContext.save()
            if settings.syncWeightToHealth {
                Task {
                    do {
                        try await health.saveBodyMass(kg: kg, at: Date())
                    } catch {}
                }
            }
            toast = "Weight \(String(format: "%.1f", settings.weightUnitIsKg ? kg : v)) logged!"
            onDismiss()
        } catch {
            toast = "Could not save"
        }
    }
}
