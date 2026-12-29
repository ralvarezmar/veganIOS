import Foundation
import SwiftUI
import UIKit
import UserNotifications

enum B12ReminderSettings {
    static let enabledKey = "b12_reminder_enabled"
    static let hourKey = "b12_reminder_hour"
    static let defaultHour = 9
    static let minuteKey = "b12_reminder_minute"
    static let intervalDaysKey = "b12_reminder_interval_days"
    static let weekdaysKey = "b12_reminder_weekdays"
    static let requestPrefix = "b12-reminder-"
    static let takenDaysKey = "b12_taken_days"
    static let categoryIdentifier = "b12-reminder"
    static let takenActionIdentifier = "b12-taken"
    static let maxTakenDays = 400
    static let weekdaysMode = 0
    static let allWeekdays = 0b1111111

    static func storedWeekdays(
        defaults: UserDefaults = .standard,
        today: Date = Date(),
        calendar: Calendar = .current
    ) -> Int {
        if let stored = defaults.object(forKey: weekdaysKey) as? Int {
            return stored
        }
        let wasWeekly = defaults.object(forKey: intervalDaysKey) as? Int == 7
        let migrated = wasWeekly ? b12WeekdayBit(b12IsoWeekday(of: today, calendar: calendar)) : allWeekdays
        defaults.set(migrated, forKey: weekdaysKey)
        return migrated
    }
}

func b12WeekdayBit(_ isoWeekday: Int) -> Int {
    1 << (isoWeekday - 1)
}

func b12IsoWeekday(of date: Date, calendar: Calendar) -> Int {
    (calendar.component(.weekday, from: date) + 5) % 7 + 1
}

func b12ReminderDates(
    from: Date,
    hour: Int,
    minute: Int,
    intervalDays: Int,
    weekdays: Int = B12ReminderSettings.allWeekdays,
    count: Int,
    calendar: Calendar
) -> [Date] {
    guard count > 0 else { return [] }

    let startOfDay = calendar.startOfDay(for: from)
    guard var nextDate = calendar.date(
        bySettingHour: hour,
        minute: minute,
        second: 0,
        of: startOfDay
    ) else {
        return []
    }
    if nextDate <= from {
        guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: nextDate) else {
            return []
        }
        nextDate = tomorrow
    }

    if intervalDays == B12ReminderSettings.weekdaysMode {
        let selected = weekdays & B12ReminderSettings.allWeekdays
        let mask = selected == 0 ? B12ReminderSettings.allWeekdays : selected
        var dates: [Date] = []
        var day = nextDate
        while dates.count < count {
            if mask & b12WeekdayBit(b12IsoWeekday(of: day, calendar: calendar)) != 0 {
                dates.append(day)
            }
            guard let following = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = following
        }
        return dates
    }

    let interval = max(intervalDays, 1)
    var dates: [Date] = []
    for _ in 0..<count {
        dates.append(nextDate)
        guard let followingDate = calendar.date(byAdding: .day, value: interval, to: nextDate) else {
            break
        }
        nextDate = followingDate
    }
    return dates
}

let b12ReminderMessageKeys = (1...20).map { "b12_reminder_message_\($0)" }

/// Random message index in `0..<count`, different from `previous` when there is more than one.
func nextB12MessageIndex<G: RandomNumberGenerator>(previous: Int?, count: Int, using generator: inout G) -> Int {
    guard count > 1 else { return 0 }
    guard let previous, (0..<count).contains(previous) else {
        return Int.random(in: 0..<count, using: &generator)
    }
    let candidate = Int.random(in: 0..<(count - 1), using: &generator)
    return candidate >= previous ? candidate + 1 : candidate
}

func b12DayKey(_ date: Date, calendar: Calendar) -> String {
    let components = calendar.dateComponents([.year, .month, .day], from: date)
    return String(format: "%04d-%02d-%02d", components.year ?? 0, components.month ?? 0, components.day ?? 0)
}

struct B12Streak: Equatable {
    let current: Int
    let best: Int
}

/// Consecutive days with B12 taken. Only reminder weekdays break a streak; a taken day always counts,
/// and today does not break it until the day is over.
func computeB12Streak(takenDays: Set<String>, weekdays: Int, now: Date, calendar: Calendar) -> B12Streak {
    guard let earliest = takenDays.min() else { return B12Streak(current: 0, best: 0) }
    let selected = weekdays & B12ReminderSettings.allWeekdays
    let mask = selected == 0 ? B12ReminderSettings.allWeekdays : selected
    var day = calendar.startOfDay(for: now)
    let todayKey = b12DayKey(day, calendar: calendar)
    var current: Int?
    var run = 0
    var best = 0
    while true {
        let key = b12DayKey(day, calendar: calendar)
        if key < earliest { break }
        if takenDays.contains(key) {
            run += 1
        } else if key != todayKey && mask & b12WeekdayBit(b12IsoWeekday(of: day, calendar: calendar)) != 0 {
            if current == nil { current = run }
            best = max(best, run)
            run = 0
        }
        guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
        day = previous
    }
    best = max(best, run)
    return B12Streak(current: current ?? run, best: best)
}

enum B12TakenStore {
    static func days(defaults: UserDefaults = .standard) -> Set<String> {
        Set(defaults.stringArray(forKey: B12ReminderSettings.takenDaysKey) ?? [])
    }

    static func isTakenToday(
        defaults: UserDefaults = .standard,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> Bool {
        days(defaults: defaults).contains(b12DayKey(now, calendar: calendar))
    }

    @discardableResult
    static func markTakenToday(
        defaults: UserDefaults = .standard,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> Set<String> {
        var updated = days(defaults: defaults)
        updated.insert(b12DayKey(now, calendar: calendar))
        let kept = Array(updated.sorted().suffix(B12ReminderSettings.maxTakenDays))
        defaults.set(kept, forKey: B12ReminderSettings.takenDaysKey)
        return Set(kept)
    }
}

enum B12ReminderScheduler {
    static func registerCategory() {
        let taken = UNNotificationAction(
            identifier: B12ReminderSettings.takenActionIdentifier,
            title: L("b12_taken_action"),
            options: []
        )
        let category = UNNotificationCategory(
            identifier: B12ReminderSettings.categoryIdentifier,
            actions: [taken],
            intentIdentifiers: [],
            options: []
        )
        UNUserNotificationCenter.current().setNotificationCategories([
            category,
            VitaminDReminderScheduler.notificationCategory(),
        ])
    }

    @discardableResult
    static func markTakenToday() async -> Set<String> {
        let days = B12TakenStore.markTakenToday()
        let center = UNUserNotificationCenter.current()
        let delivered = await center.deliveredNotifications()
            .map(\.request.identifier)
            .filter { $0.hasPrefix(B12ReminderSettings.requestPrefix) }
        center.removeDeliveredNotifications(withIdentifiers: delivered)
        await refresh()
        return days
    }

    static func refreshIfEnabled() {
        guard UserDefaults.standard.bool(forKey: B12ReminderSettings.enabledKey) else {
            Task {
                await removePendingReminders()
            }
            return
        }
        Task {
            await refresh()
        }
    }

    static func refresh() async {
        guard UserDefaults.standard.bool(forKey: B12ReminderSettings.enabledKey) else {
            await removePendingReminders()
            return
        }

        await removePendingReminders()
        let calendar = Calendar.current
        let now = Date()
        // When today is already marked, start after today so its reminder is skipped.
        let from = B12TakenStore.isTakenToday(now: now, calendar: calendar)
            ? calendar.date(byAdding: .second, value: -1, to: calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) ?? now) ?? now
            : now
        let dates = b12ReminderDates(
            from: from,
            hour: UserDefaults.standard.object(forKey: B12ReminderSettings.hourKey) as? Int ?? B12ReminderSettings.defaultHour,
            minute: UserDefaults.standard.integer(forKey: B12ReminderSettings.minuteKey),
            intervalDays: B12ReminderSettings.weekdaysMode,
            weekdays: B12ReminderSettings.storedWeekdays(),
            count: 30,
            calendar: calendar
        )

        let center = UNUserNotificationCenter.current()
        var generator = SystemRandomNumberGenerator()
        var messageIndex: Int?
        for (index, date) in dates.enumerated() {
            let nextMessage = nextB12MessageIndex(
                previous: messageIndex,
                count: b12ReminderMessageKeys.count,
                using: &generator
            )
            messageIndex = nextMessage
            let content = UNMutableNotificationContent()
            content.title = L("b12_reminder_title")
            content.body = L(b12ReminderMessageKeys[nextMessage])
            content.sound = .default
            content.categoryIdentifier = B12ReminderSettings.categoryIdentifier
            let components = calendar.dateComponents(
                [.year, .month, .day, .hour, .minute],
                from: date
            )
            let trigger = UNCalendarNotificationTrigger(
                dateMatching: components,
                repeats: false
            )
            let request = UNNotificationRequest(
                identifier: "\(B12ReminderSettings.requestPrefix)\(index)",
                content: content,
                trigger: trigger
            )
            try? await center.add(request)
        }
    }

    static func removePendingReminders() async {
        let center = UNUserNotificationCenter.current()
        let identifiers: [String] = await withCheckedContinuation {
            (continuation: CheckedContinuation<[String], Never>) in
            center.getPendingNotificationRequests { requests in
                continuation.resume(
                    returning: requests
                        .map(\.identifier)
                        .filter { $0.hasPrefix(B12ReminderSettings.requestPrefix) }
                )
            }
        }
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
    }
}

struct ReminderSettingsView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    @AppStorage(B12ReminderSettings.enabledKey) private var b12Enabled = false
    @AppStorage(B12ReminderSettings.hourKey) private var b12Hour = B12ReminderSettings.defaultHour
    @AppStorage(B12ReminderSettings.minuteKey) private var b12Minute = 0
    @AppStorage(B12ReminderSettings.weekdaysKey) private var b12Weekdays = B12ReminderSettings.storedWeekdays()
    @AppStorage(VitaminDReminderSettings.enabledKey) private var vitaminDEnabled = false
    @AppStorage(VitaminDReminderSettings.hourKey) private var vitaminDHour = VitaminDReminderSettings.defaultHour
    @AppStorage(VitaminDReminderSettings.minuteKey) private var vitaminDMinute = 0
    @AppStorage(VitaminDReminderSettings.frequencyKey) private var vitaminDFrequency = VitaminDFrequency.weekly.rawValue
    @AppStorage(VitaminDReminderSettings.weekdayKey) private var vitaminDWeekday = VitaminDReminderSettings.defaultWeekday
    @AppStorage(VitaminDReminderSettings.dayOfMonthKey) private var vitaminDDayOfMonth = VitaminDReminderSettings.defaultDayOfMonth
    @State private var denied = false
    @State private var nextB12: Date?
    @State private var nextVitaminD: Date?
    @State private var testStatus: String?
    @State private var update: Task<Void, Never>?

    private var frequency: VitaminDFrequency {
        VitaminDFrequency(rawValue: vitaminDFrequency) ?? .weekly
    }

    private var b12Summary: String {
        let names = reminderCalendar.shortStandaloneWeekdaySymbols
        let days = (1...7).filter { b12Weekdays & b12WeekdayBit($0) != 0 }
        let schedule = days.count == 7 ? L("reminder_daily") : days.map { names[$0 % 7] }.joined(separator: ", ")
        return schedule + " · " + time($b12Hour, $b12Minute).wrappedValue.formatted(date: .omitted, time: .shortened)
    }

    private var vitaminDSummary: String {
        let day = frequency == .monthly
            ? String(format: L("vitamin_d_day_of_month"), vitaminDDayOfMonth)
            : weekdayName(vitaminDWeekday)
        let hour = time($vitaminDHour, $vitaminDMinute).wrappedValue.formatted(date: .omitted, time: .shortened)
        return [L(frequency.titleKey), day, hour].joined(separator: " · ")
    }

    var body: some View {
        Form {
            Section {
                NavigationLink {
                    b12Form
                } label: {
                    summary(L("b12_reminder_title"), schedule: b12Enabled ? b12Summary : nil, next: nextB12)
                }
                NavigationLink {
                    vitaminDForm
                } label: {
                    summary(L("vitamin_d_reminder_title"), schedule: vitaminDEnabled ? vitaminDSummary : nil, next: nextVitaminD)
                }
            }
            permissions
            Section {
                Button(L("reminder_test")) {
                    Task { await testNotification() }
                }
                .disabled(denied)
            } footer: {
                if let testStatus { Text(testStatus) }
            }
        }
        .navigationTitle(L("settings_reminders"))
        .navigationBarTitleDisplayMode(.inline)
        .task(id: scenePhase) { await loadNotifications() }
    }

    private func summary(_ title: String, schedule: String?, next: Date?) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
            Text(schedule ?? L("reminder_off"))
                .appFont(.footnote)
                .foregroundStyle(.secondary)
            if schedule != nil { nextNotification(next) }
        }
    }

    @ViewBuilder private func nextNotification(_ date: Date?) -> some View {
        if !denied, let date {
            Text(LF("reminder_next", date.formatted(date: .abbreviated, time: .shortened)))
                .appFont(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder private var permissions: some View {
        if denied {
            Section {
                Label(L("reminder_denied"), systemImage: "bell.slash")
                Button(L("permission_settings")) {
                    if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                        openURL(url)
                    }
                }
            }
        }
    }

    private var b12Form: some View {
        Form {
            Section {
                Toggle(L("b12_reminder_title"), isOn: $b12Enabled)
                if b12Enabled {
                    DatePicker(L("b12_reminder_time"), selection: time($b12Hour, $b12Minute), displayedComponents: .hourAndMinute)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(L("b12_reminder_weekdays"))
                        B12WeekdayPicker(selection: $b12Weekdays)
                    }
                    nextNotification(nextB12)
                }
            }
            permissions
        }
        .navigationTitle(L("b12_reminder_title"))
        .task(id: scenePhase) { await loadNotifications() }
        .onChange(of: b12Enabled) { _, enabled in
            rescheduleB12(requestPermission: enabled)
        }
        .onChange(of: [b12Hour, b12Minute, b12Weekdays]) { _, _ in
            if b12Enabled { rescheduleB12() }
        }
    }

    private var vitaminDForm: some View {
        Form {
            Section {
                Toggle(L("vitamin_d_reminder_title"), isOn: $vitaminDEnabled)
                if vitaminDEnabled {
                    DatePicker(L("b12_reminder_time"), selection: time($vitaminDHour, $vitaminDMinute), displayedComponents: .hourAndMinute)
                    Picker(L("b12_reminder_frequency"), selection: $vitaminDFrequency) {
                        ForEach(VitaminDFrequency.allCases) { item in
                            Text(L(item.titleKey)).tag(item.rawValue)
                        }
                    }
                    if frequency == .monthly {
                        Stepper(String(format: L("vitamin_d_day_of_month"), vitaminDDayOfMonth), value: $vitaminDDayOfMonth, in: 1...31)
                    } else {
                        Picker(L("vitamin_d_weekday"), selection: $vitaminDWeekday) {
                            ForEach(1...7, id: \.self) { day in
                                Text(weekdayName(day)).tag(day)
                            }
                        }
                    }
                    nextNotification(nextVitaminD)
                }
            } footer: {
                if vitaminDEnabled && frequency == .monthly {
                    Text(L("vitamin_d_day_of_month_note"))
                }
            }
            permissions
        }
        .navigationTitle(L("vitamin_d_reminder_title"))
        .task(id: scenePhase) { await loadNotifications() }
        .onChange(of: vitaminDEnabled) { _, enabled in
            rescheduleVitaminD(requestPermission: enabled)
        }
        .onChange(of: [vitaminDHour, vitaminDMinute, vitaminDDayOfMonth]) { _, _ in
            rescheduleVitaminD()
        }
        .onChange(of: [vitaminDFrequency, vitaminDWeekday]) { _, _ in
            UserDefaults.standard.removeObject(forKey: VitaminDReminderSettings.anchorDayKey)
            rescheduleVitaminD()
        }
    }

    private func time(_ hour: Binding<Int>, _ minute: Binding<Int>) -> Binding<Date> {
        Binding {
            Calendar.current.date(bySettingHour: hour.wrappedValue, minute: minute.wrappedValue, second: 0, of: Date()) ?? Date()
        } set: { date in
            let components = Calendar.current.dateComponents([.hour, .minute], from: date)
            hour.wrappedValue = components.hour ?? hour.wrappedValue
            minute.wrappedValue = components.minute ?? minute.wrappedValue
        }
    }

    private func weekdayName(_ day: Int) -> String {
        reminderCalendar.standaloneWeekdaySymbols[min(max(day, 1), 7) % 7].localizedCapitalized
    }

    private func rescheduleB12(requestPermission: Bool = false) {
        nextB12 = nil
        enqueue {
            if requestPermission, !(await authorize()) { b12Enabled = false }
            await B12ReminderScheduler.refresh()
        }
    }

    private func rescheduleVitaminD(requestPermission: Bool = false) {
        nextVitaminD = nil
        enqueue {
            if requestPermission, !(await authorize()) { vitaminDEnabled = false }
            await VitaminDReminderScheduler.refresh()
        }
    }

    private func enqueue(_ operation: @escaping @MainActor () async -> Void) {
        let previous = update
        update = Task { @MainActor in
            await previous?.value
            await operation()
            await loadNotifications()
        }
    }

    private func loadNotifications() async {
        let center = UNUserNotificationCenter.current()
        denied = await center.notificationSettings().authorizationStatus == .denied
        let pending = await center.pendingNotificationRequests()
        func next(_ prefix: String) -> Date? {
            pending.filter { $0.identifier.hasPrefix(prefix) }
                .compactMap { ($0.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate() }
                .min()
        }
        nextB12 = next(B12ReminderSettings.requestPrefix)
        nextVitaminD = next(VitaminDReminderSettings.requestPrefix)
    }

    private func authorize() async -> Bool {
        let center = UNUserNotificationCenter.current()
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) == true
        denied = await center.notificationSettings().authorizationStatus == .denied
        return granted
    }

    private func testNotification() async {
        testStatus = nil
        guard await authorize() else { return }
        let content = UNMutableNotificationContent()
        content.title = L("app_name")
        content.body = L("reminder_test_body")
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 10, repeats: false)
        let request = UNNotificationRequest(identifier: "reminder-preview", content: content, trigger: trigger)
        do {
            try await UNUserNotificationCenter.current().add(request)
            testStatus = L("reminder_test_scheduled")
        } catch {
            testStatus = error.localizedDescription
        }
    }
}

private var reminderCalendar: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.locale = Locale(identifier: Bundle.main.preferredLocalizations.first ?? "es")
    return calendar
}

private struct B12WeekdayPicker: View {
    @Binding var selection: Int

    var body: some View {
        let shortNames = reminderCalendar.veryShortStandaloneWeekdaySymbols
        let fullNames = reminderCalendar.standaloneWeekdaySymbols
        HStack(spacing: 6) {
            ForEach(1...7, id: \.self) { isoWeekday in
                let bit = b12WeekdayBit(isoWeekday)
                let symbolIndex = isoWeekday % 7
                let isOn = selection & bit != 0
                Button {
                    let updated = selection ^ bit
                    if updated != 0 { selection = updated }
                } label: {
                    Text(shortNames[symbolIndex])
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 36)
                        .background(Circle().fill(isOn ? Color.accentColor : Color(.secondarySystemFill)))
                        .foregroundStyle(isOn ? Color.white : Color.primary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(fullNames[symbolIndex])
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .padding(.vertical, 4)
    }
}
