import SwiftUI
import SwiftData
import DesignSystem

/// Alarms — honest about what third-party alarms can and cannot do on iOS.
struct AlarmsScreen: View {
    @Environment(\.hPalette) private var palette
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \AlarmModel.createdAt) private var alarms: [AlarmModel]

    @State private var editing: AlarmModel?
    @State private var showAdd = false

    var body: some View {
        Group {
            if alarms.isEmpty {
                HEmptyState(
                    systemImage: "alarm",
                    title: "No alarms",
                    message: "Wake-ups, medicine, school runs.",
                    actionTitle: "Add an Alarm"
                ) { showAdd = true }
            } else {
                List {
                    ForEach(alarms) { alarm in
                        AlarmRow(alarm: alarm) { resync() }
                            .contentShape(Rectangle())
                            .onTapGesture { editing = alarm }
                    }
                    .onDelete(perform: delete)

                    Section {
                        // The honesty footer — a promise we can keep.
                        Text("Alarms ring as notifications. They can't sound if notifications are off, Focus silences them, or the device is powered down — unlike the built-in Clock app.")
                            .font(TypeScale.footnote)
                            .foregroundStyle(palette.textTertiary)
                    }
                }
            }
        }
        .background(palette.surfacePrimary)
        .navigationTitle(Text("Alarms"))
        .toolbar {
            ToolbarItem {
                Button { showAdd = true } label: { Label("Add an Alarm", systemImage: "plus") }
            }
        }
        .sheet(isPresented: $showAdd) {
            AlarmEditSheet(alarm: nil) { resync() }
        }
        .sheet(item: $editing) { alarm in
            AlarmEditSheet(alarm: alarm) { resync() }
        }
    }

    private func delete(at offsets: IndexSet) {
        for index in offsets { modelContext.delete(alarms[index]) }
        resync()
    }

    private func resync() {
        let current = alarms
        Task { await AlarmScheduler.sync(alarms: current) }
    }
}

private struct AlarmRow: View {
    @Environment(\.hPalette) private var palette
    @Bindable var alarm: AlarmModel
    let onChange: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(timeText)
                    .font(TypeScale.timerMedium)
                    .foregroundStyle(alarm.enabled ? palette.textPrimary : palette.textTertiary)
                Text(subtitle)
                    .font(TypeScale.footnote)
                    .foregroundStyle(palette.textSecondary)
            }
            Spacer()
            Toggle("", isOn: $alarm.enabled)
                .labelsHidden()
                .onChange(of: alarm.enabled) { onChange() }
        }
        .frame(minHeight: Layout.minTouchTarget)
        .accessibilityElement(children: .combine)
    }

    private var timeText: String {
        let components = DateComponents(hour: alarm.hour, minute: alarm.minute)
        let date = Calendar.current.date(from: components) ?? .now
        return date.formatted(date: .omitted, time: .shortened)
    }

    private var subtitle: String {
        var parts: [String] = []
        if !alarm.label.isEmpty { parts.append(alarm.label) }
        if !alarm.repeatWeekdays.isEmpty {
            let symbols = Calendar.current.shortWeekdaySymbols
            parts.append(alarm.repeatWeekdays.map { symbols[$0 - 1] }.joined(separator: " "))
        } else {
            parts.append(String(localized: "Once"))
        }
        return parts.joined(separator: " · ")
    }
}

/// Create/edit one alarm: time wheel, label, repeat-day chips.
private struct AlarmEditSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let alarm: AlarmModel?
    let onSave: () -> Void

    @State private var time = Date.now
    @State private var label = ""
    @State private var repeatMask = 0

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("Time", selection: $time, displayedComponents: .hourAndMinute)
                TextField("Label (optional)", text: $label)
                weekdayChips
            }
            .navigationTitle(alarm == nil ? Text("New Alarm") : Text("Edit Alarm"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                }
            }
            .onAppear(perform: load)
        }
    }

    private var weekdayChips: some View {
        // Chips ordered by the user's locale (Mon-first in most places).
        let calendar = Calendar.current
        let ordered = (0..<7).map { (calendar.firstWeekday - 1 + $0) % 7 + 1 }
        return HStack(spacing: Spacing.xs) {
            ForEach(ordered, id: \.self) { weekday in
                let isOn = repeatMask & (1 << weekday) != 0
                HTag(
                    "\(calendar.veryShortWeekdaySymbols[weekday - 1])",
                    isSelected: isOn
                ) {
                    if isOn { repeatMask &= ~(1 << weekday) } else { repeatMask |= (1 << weekday) }
                }
            }
        }
    }

    private func load() {
        guard let alarm else { return }
        var components = DateComponents()
        components.hour = alarm.hour
        components.minute = alarm.minute
        time = Calendar.current.date(from: components) ?? .now
        label = alarm.label
        repeatMask = alarm.repeatDaysMask
    }

    private func save() {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: time)
        if let alarm {
            alarm.hour = parts.hour ?? 7
            alarm.minute = parts.minute ?? 0
            alarm.label = label
            alarm.repeatDaysMask = repeatMask
        } else {
            modelContext.insert(AlarmModel(
                hour: parts.hour ?? 7,
                minute: parts.minute ?? 0,
                label: label,
                repeatDaysMask: repeatMask
            ))
        }
        onSave()
        dismiss()
    }
}
