import Foundation

public struct StudyActivity {
    public let date: Date
    public let seconds: Int

    public init(date: Date, seconds: Int) {
        self.date = date
        self.seconds = seconds
    }

    public static func dailySeconds(_ activities: [Self], on date: Date, calendar: Calendar = .current) -> Int {
        activities.filter { calendar.isDate($0.date, inSameDayAs: date) }.reduce(0) { $0 + $1.seconds }
    }

    public static func streak(_ activities: [Self], today: Date, calendar: Calendar = .current) -> Int {
        let days = Set(activities.map { calendar.startOfDay(for: $0.date) })
        var day = calendar.startOfDay(for: today)
        if !days.contains(day), let yesterday = calendar.date(byAdding: .day, value: -1, to: day) {
            day = yesterday
        }
        var count = 0
        while days.contains(day) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return count
    }
}

public enum StudyMetrics {
    /// Counts distinct vocabulary items answered correctly on each lesson's latest completed attempt.
    public static func vocabulary(in language: Language, latestMisses: [String: Set<String>]) -> Int {
        let recalled = language.lessons.flatMap { lesson -> [String] in
            guard let misses = latestMisses[lesson.id] else { return [] }
            return lesson.exercises.filter { !misses.contains($0.id) }.flatMap(\.vocabulary)
        }
        return Set(recalled).count
    }
}
