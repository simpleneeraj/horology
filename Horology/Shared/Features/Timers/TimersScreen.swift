import SwiftUI
import SwiftData
import UserNotifications
import DesignSystem
import FocusKit

/// Concurrent named timers (Free: 2 · Pro: unlimited).
struct TimersScreen: View {
    @Environment(\.hPalette) private var palette
    @Environment(\.modelContext) private var modelContext
    @Environment(ProStore.self) private var pro
    @Query(sort: \NamedTimerModel.sortOrder) private var timers: [NamedTimerModel]

    @State private var showAdd = false
    @State private var showPaywall = false

    var body: some View {
        Group {
            if timers.isEmpty {
                HEmptyState(
                    systemImage: "timer",
                    title: "No timers yet",
                    message: "Chai · 4:00 is a classic.",
                    actionTitle: "Add a Timer"
                ) { requestAdd() }
            } else {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    ScrollView {
                        LazyVStack(spacing: Spacing.md) {
                            ForEach(timers) { model in
                                TimerRow(model: model, now: context.date)
                                    .contextMenu {
                                        Button(role: .destructive) {
                                            delete(model)
                                        } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                            }
                        }
                        .padding(Spacing.lg)
                    }
                }
            }
        }
        .background(palette.surfacePrimary)
        .navigationTitle(Text("Timers"))
        .toolbar {
            ToolbarItem {
                Button { requestAdd() } label: { Label("Add a Timer", systemImage: "plus") }
            }
        }
        .sheet(isPresented: $showAdd) { AddTimerSheet() }
        .sheet(isPresented: $showPaywall) {
            PaywallView(feature: .unlimitedTimers)
        }
    }

    private func requestAdd() {
        if timers.count >= ProStore.freeTimerLimit && !pro.isPro {
            showPaywall = true
        } else {
            showAdd = true
        }
    }

    private func delete(_ model: NamedTimerModel) {
        cancelNotification(for: model.timerID)
        modelContext.delete(model)
    }

    private func cancelNotification(for id: UUID) {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: ["timer-\(id)"])
    }
}

/// One timer card with live countdown and controls.
private struct TimerRow: View {
    @Environment(\.hPalette) private var palette
    let model: NamedTimerModel
    let now: Date

    var body: some View {
        let engine = model.engine
        let remaining = engine.remaining(at: now)
        let finished = engine.isFinished(at: now)

        HCard {
            HStack(spacing: Spacing.lg) {
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    Text(model.name.isEmpty ? "Timer" : model.name)
                        .font(TypeScale.headline)
                        .foregroundStyle(palette.textPrimary)
                    Text(Duration.seconds(remaining).formatted(.time(pattern: .minuteSecond)))
                        .font(TypeScale.timerMedium)
                        .foregroundStyle(finished ? palette.positive : palette.textPrimary)
                }
                Spacer()
                controls(engine: engine, finished: finished)
            }
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func controls(engine: CountdownTimer, finished: Bool) -> some View {
        HStack(spacing: Spacing.sm) {
            switch engine.state {
            case .idle:
                circleButton("play.fill", label: "Start") { start() }
            case .running where finished:
                circleButton("arrow.counterclockwise", label: "Reset") { reset() }
            case .running:
                circleButton("pause.fill", label: "Pause") { pause() }
            case .paused:
                circleButton("play.fill", label: "Resume") { resume() }
                circleButton("arrow.counterclockwise", label: "Reset") { reset() }
            }
        }
    }

    private func circleButton(
        _ symbol: String, label: LocalizedStringKey, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(TypeScale.headline)
                .foregroundStyle(palette.textOnAccent)
                .frame(width: Layout.minTouchTarget, height: Layout.minTouchTarget)
                .background(palette.accent)
                .clipShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(label))
    }

    // MARK: Intents — mutate the model through the engine mapping.

    private func start() {
        var engine = model.engine
        engine.start(at: .now)
        model.engine = engine
        scheduleNotification(engine)
    }

    private func pause() {
        var engine = model.engine
        engine.pause(at: .now)
        model.engine = engine
        cancel()
    }

    private func resume() {
        var engine = model.engine
        engine.resume(at: .now)
        model.engine = engine
        scheduleNotification(engine)
    }

    private func reset() {
        var engine = model.engine
        engine.reset()
        model.engine = engine
        cancel()
    }

    private func scheduleNotification(_ engine: CountdownTimer) {
        guard let end = engine.endDate else { return }
        let content = UNMutableNotificationContent()
        content.title = model.name.isEmpty
            ? String(localized: "Timer done")
            : model.name
        content.body = String(localized: "Time's up.")
        content.sound = .default
        content.interruptionLevel = .timeSensitive
        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute, .second], from: end
        )
        UNUserNotificationCenter.current().add(UNNotificationRequest(
            identifier: "timer-\(model.timerID)",
            content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        ))
    }

    private func cancel() {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: ["timer-\(model.timerID)"])
    }
}

/// Name + duration entry, with the presets the spec calls out.
private struct AddTimerSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \NamedTimerModel.sortOrder) private var timers: [NamedTimerModel]

    @State private var name = ""
    @State private var minutes = 4

    private let presets: [(name: String, minutes: Int)] = [
        ("Chai", 4), ("Eggs", 7), ("Rice", 12), ("Nap", 20),
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section("Timer") {
                    TextField("Name (optional)", text: $name)
                    Stepper(value: $minutes, in: 1...240) {
                        Text("\(minutes) min")
                            .tickingDigits()
                    }
                }
                Section("Presets") {
                    HStack(spacing: Spacing.sm) {
                        ForEach(presets, id: \.name) { preset in
                            HTag("\(preset.name) · \(preset.minutes):00",
                                 isSelected: name == preset.name && minutes == preset.minutes) {
                                name = preset.name
                                minutes = preset.minutes
                            }
                        }
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle(Text("New Timer"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { add() }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 440, minHeight: 420)
        #endif
    }

    private func add() {
        let nextOrder = (timers.last?.sortOrder ?? -1) + 1
        modelContext.insert(NamedTimerModel(
            name: name,
            durationSeconds: minutes * 60,
            sortOrder: nextOrder
        ))
        dismiss()
    }
}
