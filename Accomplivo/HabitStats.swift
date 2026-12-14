import Foundation

/// Pure date logic for habit history and streaks (unit-tested; no SwiftData dependency).
enum HabitStats {
    static func days(_ dates: [Date], calendar: Calendar = .current) -> Set<Date> {
        Set(dates.map { calendar.startOfDay(for: $0) })
    }

    /// Consecutive days ending today; if today isn't done yet, the streak ending yesterday still counts.
    static func currentStreak(_ dates: [Date], now: Date = .now, calendar: Calendar = .current) -> Int {
        let done = days(dates, calendar: calendar)
        var day = calendar.startOfDay(for: now)
        if !done.contains(day) { day = calendar.date(byAdding: .day, value: -1, to: day)! }
        var count = 0
        while done.contains(day) {
            count += 1
            day = calendar.date(byAdding: .day, value: -1, to: day)!
        }
        return count
    }

    static func longestStreak(_ dates: [Date], calendar: Calendar = .current) -> Int {
        let sorted = days(dates, calendar: calendar).sorted()
        var best = 0, run = 0
        var prev: Date?
        for d in sorted {
            if let p = prev, calendar.date(byAdding: .day, value: 1, to: p) == d { run += 1 } else { run = 1 }
            best = max(best, run)
            prev = d
        }
        return best
    }

    static func isDone(_ dates: [Date], on date: Date, calendar: Calendar = .current) -> Bool {
        days(dates, calendar: calendar).contains(calendar.startOfDay(for: date))
    }

    /// Adds or removes `date`'s day. Returns the new list.
    static func toggled(_ dates: [Date], on date: Date, calendar: Calendar = .current) -> [Date] {
        let day = calendar.startOfDay(for: date)
        if days(dates, calendar: calendar).contains(day) { return dates.filter { calendar.startOfDay(for: $0) != day } }
        return dates + [day]
    }

    /// Oldest-first completion counts for the last `count` days ending at `now`.
    static func dailyCounts(_ histories: [[Date]], count: Int = 7, now: Date = .now, calendar: Calendar = .current) -> [(day: Date, done: Int)] {
        let sets = histories.map { days($0, calendar: calendar) }
        let today = calendar.startOfDay(for: now)
        return (0..<count).reversed().map { offset in
            let d = calendar.date(byAdding: .day, value: -offset, to: today)!
            return (d, sets.filter { $0.contains(d) }.count)
        }
    }
}
