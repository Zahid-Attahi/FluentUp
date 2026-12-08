import Foundation

public struct CourseProgress {
    public let completed: Set<String>
    public let nextLessonID: String?

    public init(lessons: [Lesson], completed: Set<String>) {
        self.completed = completed
        nextLessonID = lessons.first { !completed.contains($0.id) }?.id
    }

    public func isAvailable(_ lessonID: String) -> Bool {
        completed.contains(lessonID) || nextLessonID == lessonID
    }
}

public enum LessonXP {
    public static func bestByLesson(_ scores: [(lessonID: String, points: Int)]) -> [String: Int] {
        scores.reduce(into: [:]) { best, score in
            best[score.lessonID] = max(best[score.lessonID, default: 0], score.points)
        }
    }

    public static func points(correctCount: Int, exerciseCount: Int) -> Int {
        max(0, min(correctCount, exerciseCount)) * 10
    }
}

public func phraseWords(_ text: String, ignoreDiacritics: Bool = false) -> [String] {
    let options: String.CompareOptions = ignoreDiacritics ? [.caseInsensitive, .diacriticInsensitive] : [.caseInsensitive]
    let normalized = text.folding(options: options, locale: Locale(identifier: "en_US_POSIX"))
        .replacingOccurrences(of: "’", with: "'")
    return normalized.split { character in
        !character.isLetter && !character.isNumber && character != "'"
    }.map { String($0).trimmingCharacters(in: CharacterSet(charactersIn: "'")) }.filter { !$0.isEmpty }
}

public struct PhraseComparison: Equatable {
    public enum Word: Equatable {
        case same(String), missing(String), extra(String), substituted(expected: String, heard: String)
    }

    public let words: [Word]
    public var isMatch: Bool {
        !words.isEmpty && words.allSatisfy { if case .same = $0 { return true }; return false }
    }

    public init(expected: String, heard: String) {
        self.init(expectedWords: phraseWords(expected), heardWords: phraseWords(heard))
    }

    init(expectedWords target: [String], heardWords heard: [String]) {
        var distance = Array(repeating: Array(repeating: 0, count: heard.count + 1), count: target.count + 1)
        for i in 0...target.count { distance[i][0] = i }
        for j in 0...heard.count { distance[0][j] = j }
        for i in target.indices {
            for j in heard.indices {
                distance[i + 1][j + 1] = min(distance[i][j] + (target[i] == heard[j] ? 0 : 1),
                                               distance[i][j + 1] + 1, distance[i + 1][j] + 1)
            }
        }
        var i = target.count
        var j = heard.count
        var result: [Word] = []
        while i > 0 || j > 0 {
            if i > 0, j > 0, target[i - 1] == heard[j - 1] {
                result.append(.same(target[i - 1]))
                i -= 1
                j -= 1
            } else if i > 0, j > 0, distance[i][j] == distance[i - 1][j - 1] + 1 {
                result.append(.substituted(expected: target[i - 1], heard: heard[j - 1]))
                i -= 1
                j -= 1
            } else if i > 0, distance[i][j] == distance[i - 1][j] + 1 {
                result.append(.missing(target[i - 1]))
                i -= 1
            } else {
                result.append(.extra(heard[j - 1]))
                j -= 1
            }
        }
        words = result.reversed()
    }
}

public enum ReviewSchedule {
    private static let intervals = [1, 3, 7, 14, 30]

    public static func next(stage: Int, remembered: Bool, now: Date) -> (stage: Int, due: Date) {
        guard remembered else { return (0, now.addingTimeInterval(600)) }
        let index = min(max(0, stage), intervals.count - 1)
        return (index + 1, now.addingTimeInterval(Double(intervals[index]) * 86_400))
    }
}

public extension CourseProgress {
    func completedLessons(in unit: CourseUnit) -> Int {
        unit.lessons.filter { completed.contains($0.id) }.count
    }

    func completedUnits(in units: [CourseUnit]) -> Int {
        units.filter { !$0.lessons.isEmpty && completedLessons(in: $0) == $0.lessons.count }.count
    }
}
