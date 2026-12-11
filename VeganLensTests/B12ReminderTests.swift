import XCTest
@testable import VeganLens

final class B12ReminderTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Madrid")!
        return calendar
    }

    func testB12MessageNeverRepeatsThePreviousOneAndCoversAll() {
        var generator = SystemRandomNumberGenerator()
        var previous: Int?
        var seen = Set<Int>()
        for _ in 0..<500 {
            let next = nextB12MessageIndex(previous: previous, count: b12ReminderMessageKeys.count, using: &generator)
            XCTAssertTrue((0..<b12ReminderMessageKeys.count).contains(next))
            XCTAssertNotEqual(next, previous)
            seen.insert(next)
            previous = next
        }
        XCTAssertEqual(seen.count, b12ReminderMessageKeys.count)
        XCTAssertEqual(nextB12MessageIndex(previous: 0, count: 1, using: &generator), 0)
    }

    func testWeeklyReminderKeepsItsWeekdayWhenMigrated() {
        let suite = "B12ReminderTests.migration"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        defaults.set(7, forKey: B12ReminderSettings.intervalDaysKey)

        let weekdays = B12ReminderSettings.storedWeekdays(
            defaults: defaults,
            today: date("2026-03-10 10:00"),
            calendar: calendar
        )

        XCTAssertEqual(weekdays, b12WeekdayBit(2))
        XCTAssertEqual(defaults.integer(forKey: B12ReminderSettings.weekdaysKey), b12WeekdayBit(2))
        defaults.removePersistentDomain(forName: suite)
    }

    func testOtherIntervalsMigrateToEveryDay() {
        let suite = "B12ReminderTests.migrationDaily"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        defaults.set(2, forKey: B12ReminderSettings.intervalDaysKey)

        XCTAssertEqual(B12ReminderSettings.storedWeekdays(defaults: defaults), B12ReminderSettings.allWeekdays)
        defaults.removePersistentDomain(forName: suite)
    }

    func testWeekdaysModeOnlyUsesSelectedDays() {
        let tuesday = date("2026-03-10 10:00")

        let dates = b12ReminderDates(
            from: tuesday,
            hour: 9,
            minute: 30,
            intervalDays: B12ReminderSettings.weekdaysMode,
            weekdays: b12WeekdayBit(1) | b12WeekdayBit(4),
            count: 3,
            calendar: calendar
        )

        XCTAssertEqual(dates, [
            date("2026-03-12 09:30"),
            date("2026-03-16 09:30"),
            date("2026-03-19 09:30"),
        ])
    }

    func testWeekdaysModeUsesTodayWhenTimeIsStillAhead() {
        let tuesdayMorning = date("2026-03-10 08:00")

        let dates = b12ReminderDates(
            from: tuesdayMorning,
            hour: 9,
            minute: 30,
            intervalDays: B12ReminderSettings.weekdaysMode,
            weekdays: b12WeekdayBit(2),
            count: 1,
            calendar: calendar
        )

        XCTAssertEqual(dates, [date("2026-03-10 09:30")])
    }

    func testWeekdaysModeWithoutDaysFallsBackToEveryDay() {
        let tuesday = date("2026-03-10 10:00")

        let dates = b12ReminderDates(
            from: tuesday,
            hour: 9,
            minute: 30,
            intervalDays: B12ReminderSettings.weekdaysMode,
            weekdays: 0,
            count: 2,
            calendar: calendar
        )

        XCTAssertEqual(dates, [date("2026-03-11 09:30"), date("2026-03-12 09:30")])
    }

    func testPastTimeUsesTomorrow() {
        let now = date("2026-03-10 10:00")

        let dates = b12ReminderDates(
            from: now,
            hour: 9,
            minute: 30,
            intervalDays: 1,
            count: 1,
            calendar: calendar
        )

        XCTAssertEqual(dates, [date("2026-03-11 09:30")])
    }

    func testUpcomingTimeUsesToday() {
        let now = date("2026-03-10 08:00")

        let dates = b12ReminderDates(
            from: now,
            hour: 9,
            minute: 30,
            intervalDays: 1,
            count: 1,
            calendar: calendar
        )

        XCTAssertEqual(dates, [date("2026-03-10 09:30")])
    }

    func testThreeDayIntervalAfterYesterdayFiringUsesTwoDaysLater() {
        let now = date("2026-03-11 08:00")
        let dates = b12ReminderDates(
            from: now,
            hour: 9,
            minute: 30,
            intervalDays: 3,
            count: 2,
            calendar: calendar
        )

        XCTAssertEqual(dates.first, date("2026-03-11 09:30"))
        XCTAssertEqual(dates.dropFirst().first, date("2026-03-14 09:30"))
    }

    func testSevenDayInterval() {
        let now = date("2026-03-10 08:00")

        let dates = b12ReminderDates(
            from: now,
            hour: 9,
            minute: 30,
            intervalDays: 7,
            count: 2,
            calendar: calendar
        )

        XCTAssertEqual(dates, [date("2026-03-10 09:30"), date("2026-03-17 09:30")])
    }

    func testMonthTransition() {
        let now = date("2026-01-31 10:00")

        let dates = b12ReminderDates(
            from: now,
            hour: 9,
            minute: 30,
            intervalDays: 3,
            count: 1,
            calendar: calendar
        )

        XCTAssertEqual(dates, [date("2026-02-01 09:30")])
    }

    func testReturnsExactlyCountSortedFutureDates() {
        let now = date("2026-03-10 08:00")

        let dates = b12ReminderDates(
            from: now,
            hour: 9,
            minute: 30,
            intervalDays: 3,
            count: 30,
            calendar: calendar
        )

        XCTAssertEqual(dates.count, 30)
        XCTAssertEqual(dates, dates.sorted())
        XCTAssertTrue(dates.allSatisfy { $0 > now })
    }

    private func date(_ value: String) -> Date {
        let parts = value.split(separator: " ")
        let dateParts = parts[0].split(separator: "-").map { Int($0)! }
        let timeParts = parts[1].split(separator: ":").map { Int($0)! }
        return calendar.date(
            from: DateComponents(
                calendar: calendar,
                timeZone: calendar.timeZone,
                year: dateParts[0],
                month: dateParts[1],
                day: dateParts[2],
                hour: timeParts[0],
                minute: timeParts[1]
            )
        )!
    }
    func testStreakIsEmptyWithoutHistory() {
        let streak = computeB12Streak(takenDays: [], weekdays: B12ReminderSettings.allWeekdays, now: date("2026-12-10 20:00"), calendar: calendar)
        XCTAssertEqual(streak, B12Streak(current: 0, best: 0))
    }

    func testTodayNotTakenYetDoesNotBreakTheStreak() {
        let taken: Set<String> = ["2026-12-07", "2026-12-08", "2026-12-09"]
        let streak = computeB12Streak(takenDays: taken, weekdays: B12ReminderSettings.allWeekdays, now: date("2026-12-10 20:00"), calendar: calendar)
        XCTAssertEqual(streak, B12Streak(current: 3, best: 3))
    }

    func testMissedReminderDayBreaksTheStreakButKeepsTheBest() {
        let taken: Set<String> = ["2026-12-03", "2026-12-04", "2026-12-05", "2026-12-06", "2026-12-08", "2026-12-09", "2026-12-10"]
        let streak = computeB12Streak(takenDays: taken, weekdays: B12ReminderSettings.allWeekdays, now: date("2026-12-10 20:00"), calendar: calendar)
        XCTAssertEqual(streak, B12Streak(current: 3, best: 4))
    }

    func testOnlySelectedWeekdaysBreakTheStreak() {
        let weekdays = b12WeekdayBit(1) | b12WeekdayBit(4)
        let taken: Set<String> = ["2026-12-03", "2026-12-07", "2026-12-10"]
        let streak = computeB12Streak(takenDays: taken, weekdays: weekdays, now: date("2026-12-10 20:00"), calendar: calendar)
        XCTAssertEqual(streak, B12Streak(current: 3, best: 3))
    }

    func testTakenOnAnExtraDayAlsoCounts() {
        let weekdays = b12WeekdayBit(1) | b12WeekdayBit(4)
        let taken: Set<String> = ["2026-12-07", "2026-12-08"]
        let streak = computeB12Streak(takenDays: taken, weekdays: weekdays, now: date("2026-12-10 20:00"), calendar: calendar)
        XCTAssertEqual(streak, B12Streak(current: 2, best: 2))
    }

    func testMarkingTakenTwiceKeepsASingleDay() {
        let suite = "B12ReminderTests.taken"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        let now = date("2026-12-10 09:00")

        XCTAssertFalse(B12TakenStore.isTakenToday(defaults: defaults, now: now, calendar: calendar))
        B12TakenStore.markTakenToday(defaults: defaults, now: now, calendar: calendar)
        B12TakenStore.markTakenToday(defaults: defaults, now: date("2026-12-10 22:00"), calendar: calendar)

        XCTAssertEqual(B12TakenStore.days(defaults: defaults), ["2026-12-10"])
        XCTAssertTrue(B12TakenStore.isTakenToday(defaults: defaults, now: now, calendar: calendar))
        defaults.removePersistentDomain(forName: suite)
    }
}
