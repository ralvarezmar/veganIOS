import Foundation
import UserNotifications

enum B12ReminderSettings {
    static let enabledKey = "b12_reminder_enabled"
    static let hourKey = "b12_reminder_hour"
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
            hour: UserDefaults.standard.integer(forKey: B12ReminderSettings.hourKey),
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
