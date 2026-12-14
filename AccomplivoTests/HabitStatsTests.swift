import XCTest
@testable import Accomplivo

final class HabitStatsTests: XCTestCase {
    var cal = Calendar(identifier: .gregorian)
    override func setUp() { cal.timeZone = TimeZone(identifier: "UTC")! }
    func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12, _ min: Int = 0) -> Date {
        cal.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }

    func testEmptyHasNoStreak() {
        XCTAssertEqual(HabitStats.currentStreak([], now: date(2026, 1, 10), calendar: cal), 0)
        XCTAssertEqual(HabitStats.longestStreak([], calendar: cal), 0)
    }
    func testStreakCountsConsecutiveDaysEndingToday() {
        let h = [date(2026, 1, 8), date(2026, 1, 9), date(2026, 1, 10)]
        XCTAssertEqual(HabitStats.currentStreak(h, now: date(2026, 1, 10, 20), calendar: cal), 3)
    }
    func testStreakSurvivesUntilEndOfToday() {
        let h = [date(2026, 1, 8), date(2026, 1, 9)]
        XCTAssertEqual(HabitStats.currentStreak(h, now: date(2026, 1, 10, 23, 59), calendar: cal), 2)
    }
    func testStreakBreaksAfterMissedDay() {
        let h = [date(2026, 1, 7), date(2026, 1, 8)]
        XCTAssertEqual(HabitStats.currentStreak(h, now: date(2026, 1, 10), calendar: cal), 0)
    }
    func testMidnightBoundary() {
        // 23:59 Jan 9 and 00:01 Jan 10 are two different days.
        let h = [date(2026, 1, 9, 23, 59), date(2026, 1, 10, 0, 1)]
        XCTAssertEqual(HabitStats.currentStreak(h, now: date(2026, 1, 10, 9), calendar: cal), 2)
    }
    func testMultipleCompletionsSameDayCountOnce() {
        let h = [date(2026, 1, 10, 8), date(2026, 1, 10, 20)]
        XCTAssertEqual(HabitStats.currentStreak(h, now: date(2026, 1, 10, 21), calendar: cal), 1)
    }
    func testMonthAndYearBoundary() {
        let h = [date(2025, 12, 30), date(2025, 12, 31), date(2026, 1, 1)]
        XCTAssertEqual(HabitStats.currentStreak(h, now: date(2026, 1, 1, 10), calendar: cal), 3)
        XCTAssertEqual(HabitStats.longestStreak(h, calendar: cal), 3)
    }
    func testLongestStreakAcrossGaps() {
        let h = [date(2026, 1, 1), date(2026, 1, 2), date(2026, 1, 5), date(2026, 1, 6), date(2026, 1, 7)]
        XCTAssertEqual(HabitStats.longestStreak(h, calendar: cal), 3)
    }
    func testToggleAddsAndRemoves() {
        let on = HabitStats.toggled([], on: date(2026, 1, 10, 9), calendar: cal)
        XCTAssertTrue(HabitStats.isDone(on, on: date(2026, 1, 10, 22), calendar: cal))
        let off = HabitStats.toggled(on, on: date(2026, 1, 10, 22), calendar: cal)
        XCTAssertTrue(off.isEmpty)
    }
    func testDailyCountsLastSevenDays() {
        let a = [date(2026, 1, 10), date(2026, 1, 9)]
        let b = [date(2026, 1, 10)]
        let counts = HabitStats.dailyCounts([a, b], count: 7, now: date(2026, 1, 10, 15), calendar: cal)
        XCTAssertEqual(counts.count, 7)
        XCTAssertEqual(counts.last?.done, 2)
        XCTAssertEqual(counts[5].done, 1)
        XCTAssertEqual(counts.first?.done, 0)
    }
}

final class ReminderTests: XCTestCase {
    func testInvalidTimeIsRejected() async {
        for (h, m) in [(24, 0), (-1, 0), (8, 60), (8, -5)] {
            do {
                try await NotificationService.scheduleDaily(id: "t", title: "t", hour: h, minute: m)
                XCTFail("expected invalidTime for \(h):\(m)")
            } catch NotificationService.ReminderError.invalidTime {}
            catch { XCTFail("wrong error \(error)") }
        }
    }
}
