import Foundation
import UserNotifications

enum VitaminDFrequency: Int, CaseIterable, Identifiable {
    case weekly = 0
    case biweekly = 1
    case monthly = 2

    var id: Int { rawValue }

    var titleKey: String {
        switch self {
        case .weekly: "vitamin_d_frequency_weekly"
        case .biweekly: "vitamin_d_frequency_biweekly"
        case .monthly: "vitamin_d_frequency_monthly"
        }
    }
}

enum VitaminDReminderSettings {
    static let enabledKey = "vitamin_d_reminder_enabled"
    static let hourKey = "vitamin_d_reminder_hour"
    static let minuteKey = "vitamin_d_reminder_minute"
    static let frequencyKey = "vitamin_d_reminder_frequency"
    static let weekdayKey = "vitamin_d_reminder_weekday"
    static let dayOfMonthKey = "vitamin_d_reminder_day_of_month"
    static let anchorDayKey = "vitamin_d_reminder_anchor_day"
    static let takenDayKey = "vitamin_d_taken_day"
    static let requestPrefix = "vitamin-d-reminder-"
    static let categoryIdentifier = "vitamin-d-reminder"
    static let takenActionIdentifier = "vitamin-d-taken"
    static let defaultHour = 10
    static let defaultWeekday = 7
    static let defaultDayOfMonth = 1
}

let vitaminDReminderMessageKeys = (1...4).map { "vitamin_d_reminder_message_\($0)" }

/// Upcoming vitamin D reminders strictly after `now`, skipping `takenDay`. Biweekly reminders repeat every 14 days
/// from `biweeklyAnchorDay`; when it is missing or on another weekday, the first upcoming `isoWeekday` becomes the
/// anchor. Monthly reminders use `dayOfMonth`, or the last day of shorter months.
func vitaminDReminderSchedule(
    now: Date,
    hour: Int,
    minute: Int,
    frequency: VitaminDFrequency,
    isoWeekday: Int,
    dayOfMonth: Int,
    biweeklyAnchorDay: String?,
    takenDay: String?,
    count: Int,
    calendar: Calendar
) -> (dates: [Date], biweeklyAnchorDay: String?) {
    func at(_ day: Date) -> Date? {
        calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day)
    }
    func isDue(_ date: Date) -> Bool {
        date > now && b12DayKey(date, calendar: calendar) != takenDay
    }

    var dates: [Date] = []
    switch frequency {
    case .monthly:
        guard let currentMonth = calendar.date(
            from: calendar.dateComponents([.year, .month], from: now)
        ) else { return ([], nil) }
        var offset = 0
        while dates.count < count, offset < count + 24 {
            defer { offset += 1 }
            guard let month = calendar.date(byAdding: .month, value: offset, to: currentMonth),
                  let days = calendar.range(of: .day, in: .month, for: month),
                  let day = calendar.date(byAdding: .day, value: min(max(dayOfMonth, 1), days.count) - 1, to: month),
                  let date = at(day),
                  isDue(date) else { continue }
            dates.append(date)
        }
        return (dates, nil)
    case .weekly, .biweekly:
        let weekday = min(max(isoWeekday, 1), 7)
        let step = frequency == .biweekly ? 14 : 7
        let anchor = frequency == .biweekly
            ? biweeklyAnchorDay.flatMap { vitaminDDate(fromDayKey: $0, calendar: calendar) }
                .flatMap { b12IsoWeekday(of: $0, calendar: calendar) == weekday ? $0 : nil }
            : nil
        var day = anchor ?? calendar.startOfDay(for: now)
        if anchor == nil {
            while b12IsoWeekday(of: day, calendar: calendar) != weekday || (at(day).map { $0 <= now } ?? true) {
                guard let nextDay = calendar.date(byAdding: .day, value: 1, to: day) else { return ([], nil) }
                day = nextDay
            }
        }
        var iterations = 0
        while dates.count < count, iterations < count + 2_000 {
            iterations += 1
            if let date = at(day), isDue(date) {
                dates.append(date)
            }
            guard let nextDay = calendar.date(byAdding: .day, value: step, to: day) else { break }
            day = nextDay
        }
        guard frequency == .biweekly else { return (dates, nil) }
        if anchor != nil { return (dates, biweeklyAnchorDay) }
        return (dates, dates.first.map { b12DayKey($0, calendar: calendar) })
    }
}

func vitaminDDate(fromDayKey key: String, calendar: Calendar) -> Date? {
    let parts = key.split(separator: "-").compactMap { Int($0) }
    guard parts.count == 3 else { return nil }
    return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
}

enum VitaminDReminderScheduler {
    static func notificationCategory() -> UNNotificationCategory {
        let taken = UNNotificationAction(
            identifier: VitaminDReminderSettings.takenActionIdentifier,
            title: L("b12_taken_action"),
            options: []
        )
        return UNNotificationCategory(
            identifier: VitaminDReminderSettings.categoryIdentifier,
            actions: [taken],
            intentIdentifiers: [],
            options: []
        )
    }

    static func markTakenToday(now: Date = Date(), defaults: UserDefaults = .standard) async {
        defaults.set(b12DayKey(now, calendar: .current), forKey: VitaminDReminderSettings.takenDayKey)
        let center = UNUserNotificationCenter.current()
        let delivered = await center.deliveredNotifications()
            .map(\.request.identifier)
            .filter { $0.hasPrefix(VitaminDReminderSettings.requestPrefix) }
        center.removeDeliveredNotifications(withIdentifiers: delivered)
        await refresh()
    }

    static func refreshIfEnabled() {
        Task {
            await refresh()
        }
    }

    static func refresh() async {
        await removePendingReminders()
        let defaults = UserDefaults.standard
        guard defaults.bool(forKey: VitaminDReminderSettings.enabledKey) else { return }

        func stored(_ key: String, default value: Int) -> Int {
            defaults.object(forKey: key) == nil ? value : defaults.integer(forKey: key)
        }
        let calendar = Calendar.current
        let schedule = vitaminDReminderSchedule(
            now: Date(),
            hour: stored(VitaminDReminderSettings.hourKey, default: VitaminDReminderSettings.defaultHour),
            minute: defaults.integer(forKey: VitaminDReminderSettings.minuteKey),
            frequency: VitaminDFrequency(rawValue: defaults.integer(forKey: VitaminDReminderSettings.frequencyKey)) ?? .weekly,
            isoWeekday: stored(VitaminDReminderSettings.weekdayKey, default: VitaminDReminderSettings.defaultWeekday),
            dayOfMonth: stored(VitaminDReminderSettings.dayOfMonthKey, default: VitaminDReminderSettings.defaultDayOfMonth),
            biweeklyAnchorDay: defaults.string(forKey: VitaminDReminderSettings.anchorDayKey),
            takenDay: defaults.string(forKey: VitaminDReminderSettings.takenDayKey),
            count: 12,
            calendar: calendar
        )
        defaults.set(schedule.biweeklyAnchorDay, forKey: VitaminDReminderSettings.anchorDayKey)

        let center = UNUserNotificationCenter.current()
        var generator = SystemRandomNumberGenerator()
        var messageIndex: Int?
        for (index, date) in schedule.dates.enumerated() {
            let nextMessage = nextB12MessageIndex(
                previous: messageIndex,
                count: vitaminDReminderMessageKeys.count,
                using: &generator
            )
            messageIndex = nextMessage
            let content = UNMutableNotificationContent()
            content.title = L("vitamin_d_notification_title")
            content.body = L(vitaminDReminderMessageKeys[nextMessage])
            content.sound = .default
            content.categoryIdentifier = VitaminDReminderSettings.categoryIdentifier
            let trigger = UNCalendarNotificationTrigger(
                dateMatching: calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date),
                repeats: false
            )
            try? await center.add(UNNotificationRequest(
                identifier: "\(VitaminDReminderSettings.requestPrefix)\(index)",
                content: content,
                trigger: trigger
            ))
        }
    }

    static func removePendingReminders() async {
        let center = UNUserNotificationCenter.current()
        let identifiers = await center.pendingNotificationRequests()
            .map(\.identifier)
            .filter { $0.hasPrefix(VitaminDReminderSettings.requestPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
    }
}
