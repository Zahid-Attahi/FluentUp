import Charts
import SwiftData
import SwiftUI
import LearningCore

struct LearningHistory: DynamicProperty {
    @Query var attempts: [LessonAttempt]
    @Query var reviews: [StudyReview]
    @Query var vocabulary: [VocabularyPerformance]
    @Query var missions: [MissionRecord]
    @Query var speaking: [SpeakingSession]
    @Query var conversations: [ConversationStudioRecord]
    @Environment(\.calendar) var calendar

    func events(for language: Language, now: Date) -> [LearningEvent] {
        let lessons = attempts.filter { $0.languageID == language.id }.map {
            LearningEvent(language: language, skill: .lesson, subject: $0.lessonID, date: $0.finishedAt)
        }
        let cards = vocabulary.filter { $0.languageID == language.id }.flatMap { item in
            let days = Dictionary(grouping: item.reviewDays + [item.lastReviewed], by: calendar.startOfDay(for:))
            return days.values.compactMap { $0.max() }.map {
                LearningEvent(language: language, skill: .vocabulary, subject: item.cardID, date: $0)
            }
        }
        let missionEvents = missions.filter { $0.languageID == language.id }.compactMap { record in
            record.completedAt.map { LearningEvent(language: language, skill: .mission, subject: record.missionID, date: $0) }
        }
        let voice = speaking.filter { $0.languageID == language.id }.flatMap { session in
            let event = LearningEvent(language: language, skill: .speaking, subject: session.promptID, date: session.completedAt)
            return session.kind == SpeakingPrompt.Kind.pronunciation.rawValue ? [
                event, LearningEvent(language: language, skill: .pronunciation, subject: session.promptID,
                                     date: session.completedAt, isPrimaryActivity: false)
            ] : [event]
        }
        let prefix = "pronunciation/\(language.id)/"
        let phrases = reviews.filter { $0.key.hasPrefix(prefix) }.map {
            LearningEvent(language: language, skill: .pronunciation, subject: $0.key, date: $0.reviewedAt)
        }
        let studio = conversations.filter { $0.languageID == language.id && $0.complete }.map {
            LearningEvent(language: language, skill: .conversation, subject: $0.scenarioID, date: $0.updatedAt)
        }
        return (lessons + cards + missionEvents + voice + phrases + studio).filter { $0.date <= now }
    }
}

struct LearningInsightsView: View {
    private var history = LearningHistory()
    let language: Language
    let weekOnly: Bool

    init(language: Language, weekOnly: Bool = false) {
        self.language = language
        self.weekOnly = weekOnly
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { clock in
            let now = max(clock.date, .now)
            let events = history.events(for: language, now: now)
            let calendar = history.calendar
            let week = LearningWeek(events: events, language: language, through: now, calendar: calendar)
            let title = weekOnly ? "Weekly learning review" : "Learning Insights"
            Page {
                PageHeading(title: title, detail: "\(language.name) · Recorded practice")
                if !weekOnly {
                    let vocabulary = VocabularyOverview(language: language, reviews: history.reviews,
                                                        performance: history.vocabulary, now: now, calendar: calendar)
                    let xp = bestLessonXP(for: language, attempts: history.attempts).values.reduce(0, +)
                        + history.missions.filter { $0.languageID == language.id }.map(\.reward).reduce(0, +)
                    NavigationLink { LearningInsightsView(language: language, weekOnly: true) } label: {
                        FeatureTile(title: "Weekly learning review", detail: "\(week.activeDays) active days in the last 7 days",
                                    symbol: "calendar", tint: .fluent)
                    }
                    .buttonStyle(PressFeedback())
                    NavigationLink { LearningAchievementsView(language: language) } label: {
                        FeatureTile(title: "Achievements", detail: "Milestones from your practice", symbol: "medal", tint: .fluentGold)
                    }
                    .buttonStyle(PressFeedback())
                    .accessibilityIdentifier("insights-achievements")
                    Panel(accent: .fluentMint) {
                        SectionTitle("All-time progress")
                        metric("Lessons completed", Set(events.filter { $0.skill == .lesson }.map(\.subject)).count)
                        metric("Vocabulary due", vocabulary.due.count)
                        metric("Vocabulary mastered", vocabulary.masteredCount)
                        metric("Speaking sessions", events.filter { $0.skill == .speaking }.count)
                        metric("Missions completed", events.filter { $0.skill == .mission }.count)
                        metric("Studio sessions started", history.conversations.filter { $0.languageID == language.id }.count)
                        metric("Studio conversations completed", events.filter { $0.skill == .conversation }.count)
                        metric("XP earned", xp)
                        metric("Current learning streak", StudyActivity.streak(events.map {
                            StudyActivity(date: $0.date, seconds: 0)
                        }, today: now, calendar: calendar))
                    }
                }
                Panel(accent: .fluent) {
                    SectionTitle("Last seven days")
                    Text("\(week.activeDays) of 7 days active").font(.headline)
                    LabeledContent("Activities completed", value: week.activities.count.formatted())
                    if week.events.isEmpty {
                        Text("Your first activity will appear here. Try a short lesson or vocabulary review when you’re ready.")
                            .foregroundStyle(.secondary)
                    } else {
                        dailyChart(week, calendar: calendar)
                        if !week.mostPracticed.isEmpty {
                            LabeledContent("Most practiced", value: week.mostPracticed.map(\.title).joined(separator: ", "))
                        }
                        SectionTitle("Activity by skill")
                        ForEach(LearningSkill.allCases) { skill in metric(skill.title, week.count(skill)) }
                        Text("Vocabulary counts distinct card reviews per day. A guided pronunciation session also appears under Speaking.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                }
                Panel {
                    SectionTitle("Suggested next focus")
                    Text(nextFocus(week, now: now, calendar: calendar)).foregroundStyle(.secondary)
                }
            }
            .navigationTitle(title)
            .fluentInlineTitle()
        }
    }

    private func dailyChart(_ week: LearningWeek, calendar: Calendar) -> some View {
        Chart(week.days, id: \.self) { day in
            let count = week.activities.filter { calendar.isDate($0.date, inSameDayAs: day) }.count
            BarMark(x: .value("Day", day, unit: .day), y: .value("Activities", count))
                .foregroundStyle(Color.fluent)
                .accessibilityLabel(day.formatted(.dateTime.weekday(.wide)))
                .accessibilityValue("\(count) activities")
        }
        .chartXAxis { AxisMarks(values: .stride(by: .day)) { AxisValueLabel(format: .dateTime.weekday(.narrow)) } }
        .frame(height: 130)
    }

    private func metric(_ title: String, _ value: Int) -> some View {
        LabeledContent(title, value: value.formatted()).accessibilityElement(children: .combine)
    }

    private func nextFocus(_ week: LearningWeek, now: Date, calendar: Calendar) -> String {
        let due = VocabularyOverview(language: language, reviews: history.reviews, performance: history.vocabulary,
                                     now: now, calendar: calendar).reviewedDueCount
        if due > 0 { return "Revisit \(due) due vocabulary cards to refresh words you’ve already practiced." }
        if week.events.isEmpty { return "Start with a short lesson to establish a routine at your pace." }
        if week.count(.conversation) == 0 { return "Try a Studio conversation to use phrases in context." }
        if week.count(.speaking) == 0 { return "Try shadowing one phrase to practice its rhythm." }
        return "Choose an activity you enjoyed and come back when you’re ready. Rest days are welcome."
    }
}

struct LearningAchievementsView: View {
    private var history = LearningHistory()
    let language: Language

    init(language: Language) { self.language = language }

    var body: some View {
        let events = history.events(for: language, now: .now)
        Page {
            PageHeading(title: "Achievements", detail: "\(language.name) · Learning milestones")
            ForEach(LearningAchievement.allCases) { achievement in
                let unlocked = achievement.unlock(events: events, language: language, calendar: history.calendar)
                Panel(accent: unlocked == nil ? .fluent : .fluentGold) {
                    Label(achievement.title, systemImage: unlocked == nil ? "lock" : achievement.symbol)
                        .font(.headline)
                    Text(achievement.criteria).foregroundStyle(.secondary)
                    if let unlocked {
                        Text("Unlocked \(unlocked.formatted(date: .abbreviated, time: .omitted))")
                            .font(.footnote.weight(.semibold)).foregroundStyle(Color.fluent)
                    } else {
                        Text("Locked").font(.footnote)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("achievement-\(achievement.rawValue)")
            }
        }
        .navigationTitle("Achievements")
        .fluentInlineTitle()
    }
}

// Keep an opened day's challenges current when activity finishes in another tab.
struct DailyChallengeTracking: ViewModifier {
    @Environment(\.modelContext) private var context
    @Query private var records: [DailyLearningRecord]
    private var history = LearningHistory()

    func body(content: Content) -> some View {
        let now = Date.now
        let since = history.calendar.date(byAdding: .day, value: -3, to: now) ?? now
        let active = records.filter { $0.endsAt > since }
        let events = Dictionary(uniqueKeysWithValues: Language.available.map {
            ($0, history.events(for: $0, now: now))
        })
        let changes = active.compactMap { record -> Completion? in
            guard let prefix = record.key.split(separator: "/").first,
                  let language = Language(rawValue: String(prefix)) else { return nil }
            let completed = DailyChallenge.completed(record.completed, challenges: record.challenges,
                                                    events: events[language] ?? [], language: language, during: record.interval)
            return completed == record.completed ? nil : Completion(key: record.key, skills: completed)
        }
        content.task(id: Set(changes)) {
            guard !changes.isEmpty else { return }
            for change in changes {
                if let record = active.first(where: { $0.key == change.key }) {
                    record.storeCompletion(record.completed.union(change.skills))
                }
            }
            _ = saveChanges(context) {}
        }
    }

    private struct Completion: Hashable {
        let key: String
        let skills: Set<LearningSkill>
    }
}
