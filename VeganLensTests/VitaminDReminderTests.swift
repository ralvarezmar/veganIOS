import XCTest
@testable import VeganLens

final class VitaminDReminderTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Madrid")!
        return calendar
    }

    private func at(_ value: String) -> Date {
        let parts = value.split(whereSeparator: { "-T:".contains($0) }).compactMap { Int($0) }
        return calendar.date(from: DateComponents(
            year: parts[0], month: parts[1], day: parts[2], hour: parts[3], minute: parts[4]
        ))!
    }

    private func schedule(
        _ now: String,
        _ frequency: VitaminDFrequency,
        weekday: Int = 3,
        day: Int = 1,
        anchor: String? = nil,
        taken: String? = nil,
        count: Int = 3
    ) -> (dates: [Date], biweeklyAnchorDay: String?) {
        vitaminDReminderSchedule(
            now: at(now), hour: 10, minute: 0, frequency: frequency, isoWeekday: weekday,
            dayOfMonth: day, biweeklyAnchorDay: anchor, takenDay: taken, count: count, calendar: calendar
        )
    }

    func testWeeklyRepeatsOnTheSelectedWeekday() {
        let result = schedule("2026-01-05T12:00", .weekly)
        XCTAssertEqual(result.dates, [at("2026-01-07T10:00"), at("2026-01-14T10:00"), at("2026-01-21T10:00")])
        XCTAssertNil(result.biweeklyAnchorDay)
    }

    func testWeeklyUsesTodayWhenTheTimeIsStillAhead() {
        XCTAssertEqual(schedule("2026-01-05T08:00", .weekly, weekday: 1, count: 1).dates, [at("2026-01-05T10:00")])
    }

    func testWeeklySkipsTheDayAlreadyTaken() {
        let result = schedule("2026-01-05T08:00", .weekly, weekday: 1, taken: "2026-01-05", count: 1)
        XCTAssertEqual(result.dates, [at("2026-01-12T10:00")])
    }

    func testBiweeklyAnchorsOnTheFirstReminder() {
        let result = schedule("2026-01-05T12:00", .biweekly)
        XCTAssertEqual(result.dates, [at("2026-01-07T10:00"), at("2026-01-21T10:00"), at("2026-02-04T10:00")])
        XCTAssertEqual(result.biweeklyAnchorDay, "2026-01-07")
    }

    func testBiweeklyKeepsTheStoredAnchor() {
        let result = schedule("2026-01-15T12:00", .biweekly, anchor: "2026-01-07", count: 2)
        XCTAssertEqual(result.dates, [at("2026-01-21T10:00"), at("2026-02-04T10:00")])
        XCTAssertEqual(result.biweeklyAnchorDay, "2026-01-07")
    }

    func testBiweeklyTakenSkipsToTheNextPeriod() {
        let result = schedule("2026-01-21T08:00", .biweekly, anchor: "2026-01-07", taken: "2026-01-21", count: 1)
        XCTAssertEqual(result.dates, [at("2026-02-04T10:00")])
    }

    func testBiweeklyReanchorsWhenTheWeekdayChanged() {
        let result = schedule("2026-01-15T12:00", .biweekly, weekday: 5, anchor: "2026-01-07", count: 1)
        XCTAssertEqual(result.dates, [at("2026-01-16T10:00")])
        XCTAssertEqual(result.biweeklyAnchorDay, "2026-01-16")
    }

    func testMonthlyFallsBackToTheLastDayOfShorterMonths() {
        let result = schedule("2026-01-31T12:00", .monthly, day: 31, count: 4)
        XCTAssertEqual(result.dates, [
            at("2026-02-28T10:00"), at("2026-03-31T10:00"), at("2026-04-30T10:00"), at("2026-05-31T10:00"),
        ])
    }

    func testMonthlyTakenSkipsToTheNextMonth() {
        let result = schedule("2026-01-05T08:00", .monthly, day: 5, taken: "2026-01-05", count: 1)
        XCTAssertEqual(result.dates, [at("2026-02-05T10:00")])
    }
}
