import SwiftUI
import SwiftData
import LearningCore

struct HomeView: View {
    @Query private var plans: [LanguagePlan]
    @Query private var dailyRecords: [DailyLearningRecord]
    @Environment(\.modelContext) private var context
    private var history = LearningHistory()
    @State private var dailySaveFailed = false
    @Environment(\.calendar) private var calendar
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var today = Date.now
    @State private var lessonRoute: LessonRoute?
    @AppStorage("lessonDraftRevision") private var draftRevision = 0

    let profile: GuestProfile
    let showProfile: () -> Void

    init(profile: GuestProfile, showProfile: @escaping () -> Void) {
        self.profile = profile
        self.showProfile = showProfile
    }

    private var courseAttempts: [LessonAttempt] { history.attempts.filter { $0.languageID == profile.languageID }.sorted { $0.finishedAt > $1.finishedAt } }
    private var missionRecords: [MissionRecord] { history.missions.filter { $0.languageID == profile.languageID } }
    private var activities: [StudyActivity] {
        courseAttempts.map(\.activity) + missionRecords.compactMap { record in
            record.completedAt.map { StudyActivity(date: $0, seconds: 0) }
        }
    }
    private var finishedIDs: Set<String> { Set(courseAttempts.map(\.lessonID)) }
    private var xp: Int {
        bestLessonXP(for: profile.language, attempts: courseAttempts).values.reduce(0, +)
            + missionRecords.map(\.reward).reduce(0, +)
    }
    private var level: Level { plans.first { $0.languageID == profile.languageID }?.level ?? .a1 }
    private var path: CourseProgress { CourseProgress(lessons: profile.language.lessons, completed: finishedIDs) }
    private var next: Lesson? {
        let nextID = path.nextLessonID
        return profile.language.lessons.first { $0.id == nextID }
    }
    private var completedUnits: Int { path.completedUnits(in: profile.language.units) }
    private var studySeconds: Int { StudyActivity.dailySeconds(activities, on: today, calendar: calendar) }
    private var streak: Int {
        StudyActivity.streak(history.events(for: profile.language, now: .now).map {
            StudyActivity(date: $0.date, seconds: 0)
        }, today: today, calendar: calendar)
    }
    private var latest: Lesson? { profile.language.lessons.first { $0.id == courseAttempts.first?.lessonID } }
    private var draft: Lesson? {
        _ = draftRevision
        return profile.language.lessons.filter { path.isAvailable($0.id) && LessonDraft.load($0) != nil }.max {
            (LessonDraft.load($0)?.updated ?? .distantPast) < (LessonDraft.load($1)?.updated ?? .distantPast)
        }
    }

    var body: some View {
        Page {
            greeting
            dashboard
            if let continuation = draft ?? next ?? latest {
                lessonCard(lesson: continuation, resumesDraft: draft != nil)
            }
            TimelineView(.periodic(from: .now, by: 60)) { timeline in
                dailyLearning(at: max(timeline.date, .now))
            }
            if completedUnits > 0 { milestone }
            SectionTitle("Practice your way")
            quickActions
            SectionTitle("Your progress")
            recentMilestone
            NavigationLink { LearningInsightsView(language: profile.language) } label: {
                actionRow("Learning Insights", detail: "Activity, milestones, and XP", symbol: "chart.bar", tint: .fluent)
            }
            .buttonStyle(PressFeedback())
            .accessibilityIdentifier("home-insights")
            NavigationLink { LearningInsightsView(language: profile.language, weekOnly: true) } label: {
                actionRow("Weekly learning review", detail: "Reflect on the last seven days", symbol: "calendar", tint: .fluentMint)
            }
            .buttonStyle(PressFeedback())
            WeekActivity(dates: courseAttempts.map(\.finishedAt), today: today, calendar: calendar)
        }
        .fluentRootNavigation()
        .navigationDestination(item: $lessonRoute) { route in
            LessonView(language: route.language, lesson: route.lesson)
        }
        .onChange(of: scenePhase, initial: true) { _, _ in today = .now }
        .task {
            while !Task.isCancelled {
                guard let midnight = calendar.dateInterval(of: .day, for: today)?.end else { return }
                do {
                    try await Task.sleep(for: .seconds(max(1, midnight.timeIntervalSinceNow)))
                    today = .now
                } catch { return }
            }
        }
    }

    @ViewBuilder private func dailyLearning(at now: Date) -> some View {
        let language = profile.language
        let events = history.events(for: language, now: now)
        let day = LearningDay(date: now, calendar: calendar)
        let vocabulary = VocabularyOverview(language: language, reviews: history.reviews, performance: history.vocabulary,
                                            now: now, calendar: calendar)
        let candidates = suggestions(vocabulary: vocabulary)
        let recent = Set(events.filter { event in
            calendar.isDate(event.date, inSameDayAs: now) ||
            calendar.date(byAdding: .day, value: -1, to: now).map { yesterday in
                calendar.isDate(event.date, inSameDayAs: yesterday)
            } == true
        }.map(\.skill))
        let plan = DailySuggestion.plan(candidates, recent: recent, minutes: profile.dailyMinutes)
        let available = Set(candidates.map(\.skill)).union([.conversation])
        let record = dailyRecords.first { $0.key == DailyLearningRecord.key(for: day, language: language) }
        let interval = record?.interval ?? day.interval
        let reviewedToday = Set(events.filter {
            $0.skill == .vocabulary && $0.date >= interval.start && $0.date < interval.end
        }.map(\.subject))
        let eligibleCards = reviewedToday.union(vocabulary.due.map(\.id)).count
        let challenges = record?.challenges ?? DailyChallenge.make(due: eligibleCards, available: available, day: day)
        let completed = DailyChallenge.completed(record?.completed ?? [], challenges: challenges, events: events,
                                                language: language, during: interval)

        SectionTitle("Today’s learning plan")
        ForEach(plan) { suggestion in
            NavigationLink {
                destination(for: suggestion, vocabulary: vocabulary)
            } label: {
                actionRow(suggestion.title, detail: suggestion.reason, symbol: suggestion.skill.symbol, tint: .fluent)
            }
            .buttonStyle(PressFeedback())
            .accessibilityIdentifier(suggestion.skill == .mission ? "home-mission-recommendation" : "daily-plan-\(suggestion.skill.rawValue)")
        }
        Panel(accent: .fluentGold) {
            SectionTitle("Daily challenges")
            if completed.count == challenges.count && !challenges.isEmpty {
                Label("You completed today’s challenges", systemImage: "checkmark.seal.fill")
                    .foregroundStyle(Color.fluentMint).font(.headline)
            } else {
                Text("Try one when you have time. Rest days are welcome.")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            ForEach(challenges) { challenge in
                let count = completed.contains(challenge.skill) ? challenge.target :
                    challenge.progress(in: events, language: language, during: interval)
                VStack(alignment: .leading, spacing: 5) {
                    Label(challenge.instruction, systemImage: count == challenge.target ? "checkmark.circle.fill" : challenge.skill.symbol)
                        .font(.subheadline.weight(.semibold))
                    ProgressTrack(fraction: Double(count) / Double(challenge.target),
                                  tint: count == challenge.target ? .fluentMint : .fluentGold)
                    Text("\(count) of \(challenge.target) complete")
                        .font(.caption).foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("daily-challenge-\(challenge.skill.rawValue)")
            }
        }
        .task(id: DailyRefresh(key: DailyLearningRecord.key(for: day, language: language), completed: completed)) {
            do {
                try DailyLearningRecord.update(day: day, language: language, choices: challenges, events: events, in: context)
            } catch { dailySaveFailed = true }
        }
        .alert("Couldn’t save daily challenges", isPresented: $dailySaveFailed) {
            Button("OK", role: .cancel) {}
        }
    }

    private struct DailyRefresh: Hashable {
        let key: String
        let completed: Set<LearningSkill>
    }

    private func suggestions(vocabulary: VocabularyOverview) -> [DailySuggestion] {
        let language = profile.language
        let catalog = MissionCatalog.missions(for: language)
        var options: [DailySuggestion] = []
        if let lesson = draft ?? next ?? latest {
            options.append(.init(skill: .lesson, subject: lesson.id, title: lesson.title,
                                 reason: draft != nil ? "Pick up your unfinished lesson." :
                                    next != nil ? "This is the next lesson in your course." : "Revisit a completed lesson.",
                                 unfinished: draft != nil))
        }
        if !vocabulary.due.isEmpty {
            options.append(.init(skill: .vocabulary, subject: "", title: "Review vocabulary",
                                 reason: "\(vocabulary.due.count) cards are ready. Difficult words come first."))
        }
        if let saved = history.conversations.filter({ $0.languageID == language.id && !$0.complete && $0.progress != nil })
            .max(by: { $0.updatedAt < $1.updatedAt }),
           let scenario = StudioCatalog.scenarios(for: language).first(where: { $0.id == saved.scenarioID }) {
            options.append(.init(skill: .conversation, subject: saved.id.uuidString, title: scenario.title,
                                 reason: "Continue your saved Studio conversation.", unfinished: true))
        }
        let records = missionRecords.filter { $0.completedAt == nil }
        let resume = records.max { $0.updatedAt < $1.updatedAt }
        let completedMissions = Set(missionRecords.filter { $0.completedAt != nil }.map(\.missionID))
        let newMissions = catalog.filter { !completedMissions.contains($0.id) }
        if let mission = catalog.first(where: { $0.id == resume?.missionID }) ??
            MissionCatalog.suggested(for: level, from: newMissions) ?? newMissions.first {
            let unfinished = resume?.missionID == mission.id
            options.append(.init(skill: .mission, subject: mission.id, title: mission.title,
                                 reason: unfinished ? "Return to your unfinished mission." : "Practice using your phrases in this \(mission.level.label) mission.",
                                 unfinished: unfinished))
        }
        let speaking = history.speaking.filter { $0.languageID == language.id }.compactMap(\.activity)
        let rank = Level.allCases.firstIndex(of: level) ?? 0
        let prompts = SpeakingCatalog.prompts(for: language, kind: .shadowing)
        let suitable = prompts.filter { (Level.allCases.firstIndex(of: $0.level) ?? 0) <= rank }
        if let prompt = SpeakingRecommendation.next(language: language, prompts: suitable.isEmpty ? prompts : suitable, history: speaking) {
            let seen = speaking.contains { $0.promptID == prompt.id }
            options.append(.init(skill: .speaking, subject: prompt.id, title: "Shadow a phrase",
                                 reason: seen ? "Revisit \(prompt.topic.lowercased()) for rhythm and phrasing." : "Try \(prompt.topic.lowercased()) at \(prompt.level.label)."))
        }
        let sounds = SpeakingCatalog.prompts(for: language, kind: .pronunciation)
        let followUp = SpeakingRecommendation.next(language: language, prompts: sounds, history: speaking)
        if let followUp, speaking.filter({ $0.promptID == followUp.id }).max(by: { $0.date < $1.date })?.needsFollowUp == true {
            options.insert(.init(skill: .pronunciation, subject: followUp.id, title: followUp.topic,
                                 reason: "Revisit a sound you previously retried or reviewed."), at: 0)
        } else if let phrase = language.pronunciationPrompts.first(where: { prompt in
            !history.reviews.contains { $0.key == "pronunciation/\(language.id)/\(prompt.id)" }
        }) ?? language.pronunciationPrompts.first {
            options.append(.init(skill: .pronunciation, subject: phrase.id, title: phrase.topic,
                                 reason: "Listen to a reference and compare your recording."))
        }
        return options
    }

    @ViewBuilder private func destination(for suggestion: DailySuggestion, vocabulary: VocabularyOverview) -> some View {
        let language = profile.language
        switch suggestion.skill {
        case .lesson:
            if let lesson = language.lessons.first(where: { $0.id == suggestion.subject }) {
                LessonView(language: language, lesson: lesson)
            }
        case .vocabulary:
            FlashcardView(cards: vocabulary.due, language: language)
        case .mission:
            if let mission = MissionCatalog.missions(for: language).first(where: { $0.id == suggestion.subject }) {
                MissionView(mission: mission)
            }
        case .conversation:
            if let record = history.conversations.first(where: { $0.id.uuidString == suggestion.subject }),
               let scenario = StudioCatalog.scenarios(for: language).first(where: { $0.id == record.scenarioID }) {
                StudioChatView(record: record, scenario: scenario, partner: OfflineStudioPartner())
            }
        case .speaking, .pronunciation:
            let kind: SpeakingPrompt.Kind = suggestion.skill == .speaking ? .shadowing : .pronunciation
            if let prompt = SpeakingCatalog.prompts(for: language, kind: kind).first(where: { $0.id == suggestion.subject }) {
                SpeakingExerciseView(prompt: prompt)
            } else {
                PronunciationView(language: language, promptID: suggestion.subject)
            }
        }
    }

    @ViewBuilder private var recentMilestone: some View {
        let language = profile.language
        let events = history.events(for: language, now: .now)
        if let milestone = LearningAchievement.allCases.first(where: { achievement in
            achievement.unlock(events: events, language: language, calendar: calendar).map {
                calendar.isDate($0, inSameDayAs: today)
            } == true
        }) {
            NavigationLink { LearningAchievementsView(language: language) } label: {
                actionRow(milestone.title, detail: "Achievement unlocked today", symbol: milestone.symbol, tint: .fluentGold)
            }
            .buttonStyle(PressFeedback())
        }
    }

    private var greeting: some View {
        HStack(alignment: .center, spacing: 13) {
            BrandMark().frame(width: 45)
            PageHeading(title: greetingTitle, detail: greetingDetail)
            Button(action: showProfile) {
                SymbolBadge(symbol: "person.crop.circle", size: 46)
            }
            .buttonStyle(PressFeedback())
            .accessibilityLabel("Open profile")
        }
    }

    private var greetingTitle: String {
        let hour = calendar.component(.hour, from: today)
        return hour < 12 ? "Good morning" : hour < 18 ? "Good afternoon" : "Good evening"
    }

    private var greetingDetail: String {
        if studySeconds >= max(1, profile.dailyMinutes) * 60 {
            return "You met today’s learning goal."
        }
        if finishedIDs.isEmpty { return "Your first lesson is ready." }
        if streak > 1 { return "\(streak) days of momentum." }
        if completedUnits > 0 { return "Build on the units you’ve finished." }
        return "Pick up where you left off."
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var dashboard: some View {
        let target = max(1, profile.dailyMinutes)
        let fraction = min(Double(studySeconds) / Double(target * 60), 1)
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 11)) :
            AnyLayout(HStackLayout(alignment: .top, spacing: 8))
        return Panel(accent: .fluentMint) {
            HStack(spacing: 13) {
                DailyGoalRing(fraction: fraction)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Daily goal").font(.title3.weight(.heavy)).fontDesign(.rounded)
                    Text(studySeconds > 0 && studySeconds < 60 ?
                         "\(studySeconds) sec studied · \(target) min goal" : "\(studySeconds / 60) of \(target) minutes")
                        .font(.subheadline).foregroundStyle(.secondary)
                        .monospacedDigit()
                        .contentTransition(.numericText())
                }
                Spacer(minLength: 0)
            }
            ProgressTrack(fraction: fraction, tint: .fluentMint)
            layout {
                dashboardMetric(xp, label: "XP earned", symbol: "sparkle", tint: .fluent)
                    .accessibilityIdentifier("home-xp")
                dashboardMetric(streak, label: "Day streak", symbol: "flame.fill", tint: .fluentCoral)
                dashboardMetric(finishedIDs.count, label: "Lessons done", symbol: "checkmark.seal", tint: .fluentGold)
                    .accessibilityIdentifier("home-lessons")
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: studySeconds)
    }

    private func dashboardMetric(_ value: Int, label: String, symbol: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(value.formatted(), systemImage: symbol)
                .font(.title3.weight(.heavy)).fontDesign(.rounded)
                .foregroundStyle(tint)
            Text(label).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private var milestone: some View {
        HStack(spacing: 11) {
            SymbolBadge(symbol: "flag.checkered", tint: .fluentGold)
            VStack(alignment: .leading, spacing: 3) {
                Text(completedUnits == 1 ? "First unit complete" : "\(completedUnits) units complete")
                    .font(.headline)
                Text("A milestone in your \(profile.language.name) course.").font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    private var quickActions: some View {
        VStack(spacing: 10) {
            NavigationLink { ConversationView(language: profile.language) } label: {
                actionRow("Speak practice", detail: "Offline conversation", symbol: "bubble.left.and.bubble.right.fill", tint: .fluent)
            }
            .accessibilityIdentifier("home-ai")
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10, alignment: .top),
                                     count: typeSize.isAccessibilitySize ? 1 : 2), spacing: 10) {
                NavigationLink { PronunciationView(language: profile.language) } label: {
                    FeatureTile(title: "Pronunciation", detail: "Hear and compare", symbol: "waveform", tint: .fluentCoral)
                }.accessibilityIdentifier("home-coach")
                NavigationLink { ListeningView(language: profile.language) } label: {
                    FeatureTile(title: "Listening", detail: "Recognize phrases", symbol: "headphones", tint: .fluentMint)
                }.accessibilityIdentifier("home-listen")
            }
        }
        .buttonStyle(PressFeedback())
    }

    private func actionRow(_ title: String, detail: String, symbol: String, tint: Color) -> some View {
        Panel(accent: tint) {
            HStack(spacing: 13) {
                SymbolBadge(symbol: symbol, tint: tint)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.headline).foregroundStyle(.primary)
                    Text(detail).font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer(minLength: 2)
                Image(systemName: "arrow.up.right").foregroundStyle(tint).accessibilityHidden(true)
            }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private func lessonCard(lesson: Lesson, resumesDraft: Bool) -> some View {
        HeroSurface(symbol: "") {
            NavigationLink { LibraryView(profile: profile) } label: {
                Label("\(profile.language.name) · \(level.label)", systemImage: "globe")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 12).frame(minHeight: 44)
                    .background(.white.opacity(0.16), in: Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("home-language")
            .accessibilityHint("Change learning language")
            Label(resumesDraft ? "In progress" : next == nil ? "Review a lesson" : "Next lesson",
                  systemImage: resumesDraft ? "clock" : "sparkle")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white.opacity(0.89))
            HStack(alignment: .center, spacing: 6) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(profile.language.units.first { $0.lessons.contains { $0.id == lesson.id } }?.title ?? lesson.objective)
                        .font(.subheadline.weight(.medium))
                    Text(lesson.title).font(.title.weight(.heavy)).fontDesign(.rounded)
                        .accessibilityAddTraits(.isHeader)
                }
                Spacer(minLength: 0)
                FluentCompanion(celebrate: completedUnits > 0)
                    .frame(width: typeSize.isAccessibilitySize ? 53 : 94)
            }
            Button {
                lessonRoute = LessonRoute(language: profile.language, lesson: lesson)
            } label: {
                Label(resumesDraft ? "Resume lesson" : "Continue learning", systemImage: "arrow.right")
                    .font(.subheadline.weight(.bold))
                    .padding(.horizontal, 15).frame(minHeight: 46)
                    .foregroundStyle(Color.heroInk)
                    .background(.white, in: Capsule())
            }
            .buttonStyle(PressFeedback())
            .accessibilityIdentifier(resumesDraft ? "home-resume" : "home-continue")
        }
    }
}
