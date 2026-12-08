import SwiftUI
import SwiftData
import LearningCore

struct LearnView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query private var attempts: [LessonAttempt]
    let profile: GuestProfile

    var body: some View {
        let language = profile.language
        let complete = Set(attempts.filter { $0.languageID == language.id }.map(\.lessonID))
        let progress = CourseProgress(lessons: language.lessons, completed: complete)
        Page(loadsLazily: true) {
            PageHeading(title: "Learning path", detail: "\(language.name) · A1 Beginner")
            HeroSurface(symbol: "point.topleft.down.to.point.bottomright.curvepath.fill") {
                NavigationLink { LibraryView(profile: profile) } label: {
                    Label(language.name, systemImage: "globe")
                        .font(.subheadline.bold())
                        .padding(.horizontal, 12).frame(minHeight: 44)
                        .background(.white.opacity(0.16), in: Capsule())
                }
                .buttonStyle(.plain)
                let count = language.lessons.filter { complete.contains($0.id) }.count
                Text("\(count) of \(language.lessons.count) lessons complete")
                    .monospacedDigit()
                    .font(.title2.weight(.heavy)).fontDesign(.rounded)
                ProgressTrack(fraction: Double(count) / Double(max(1, language.lessons.count)), tint: .white)
                if let next = language.lessons.first(where: { $0.id == progress.nextLessonID }) {
                    NavigationLink { LessonView(language: language, lesson: next) } label: {
                        Label("Start next lesson", systemImage: "arrow.right")
                            .font(.subheadline.bold())
                            .padding(.horizontal, 13).frame(minHeight: 44)
                            .foregroundStyle(Color.heroInk)
                            .background(.white, in: Capsule())
                    }
                    .buttonStyle(PressFeedback())
                }
                if !MissionCatalog.missions(for: language).isEmpty {
                    NavigationLink {
                        MissionLibraryView(language: language)
                    } label: {
                        Label("Real-Life Missions", systemImage: "map")
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 13).frame(minHeight: 44)
                            .background(.white.opacity(0.16), in: Capsule())
                    }
                    .buttonStyle(PressFeedback())
                    .accessibilityIdentifier("open-missions")
                }
            }
            ForEach(Array(language.units.enumerated()), id: \.element.id) { index, unit in
                trail(unit, index: index, language: language, progress: progress)
                    .animation(reduceMotion ? nil : .easeInOut(duration: 0.28), value: complete)
            }
        }
        .navigationTitle("Learn")
        .fluentRootNavigation()
    }

    private func trail(_ unit: CourseUnit, index: Int, language: Language, progress: CourseProgress) -> some View {
        let completed = progress.completedLessons(in: unit)
        let tint: Color = [Color.fluent, .fluentMint, .fluentCoral, .fluentGold][index % 4]
        let current = unit.lessons.contains { $0.id == progress.nextLessonID }
        return VStack(alignment: .leading, spacing: 0) {
            Panel(accent: tint) {
                HStack(alignment: .top, spacing: 11) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 17).fill(tint.opacity(0.14)).rotationEffect(.degrees(-9))
                        Circle().strokeBorder(tint.opacity(0.36), style: StrokeStyle(lineWidth: 1.4, dash: [2, 3]))
                            .padding(4)
                        Image(systemName: completed == unit.lessons.count ? "flag.checkered" : unit.symbol)
                            .font(.title3.weight(.semibold)).foregroundStyle(tint)
                    }
                    .frame(width: 48, height: 48)
                    .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(completed == unit.lessons.count ? "Unit \(index + 1) complete" :
                                current ? "Unit \(index + 1) · In progress" : "Unit \(index + 1)")
                            .font(.caption.weight(.bold)).foregroundStyle(tint)
                        Text(unit.title).font(.title3.weight(.heavy)).fontDesign(.rounded)
                            .accessibilityAddTraits(.isHeader)
                        Text("\(completed) of \(unit.lessons.count) lessons")
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                ProgressTrack(fraction: Double(completed) / Double(max(1, unit.lessons.count)), tint: tint)
            }
            ForEach(Array(unit.lessons.enumerated()), id: \.element.id) { offset, lesson in
                let done = progress.completed.contains(lesson.id)
                let next = progress.nextLessonID == lesson.id
                Group {
                    if progress.isAvailable(lesson.id) {
                        NavigationLink {
                            LessonView(language: language, lesson: lesson)
                        } label: {
                            lessonRow(lesson, done: done, next: next)
                        }
                        .buttonStyle(PressFeedback())
                        .accessibilityIdentifier("lesson-\(lesson.id)")
                    } else {
                        lessonRow(lesson, done: done, next: next)
                            .accessibilityIdentifier("lesson-\(lesson.id)")
                    }
                }
                .frame(minHeight: 78)
                .padding(.leading, 76)
                .background(alignment: .leading) {
                    trailNode(offset: offset, last: offset == unit.lessons.count - 1,
                              done: done, next: next, tint: tint)
                }
            }
        }
    }

    private func trailNode(offset: Int, last: Bool, done: Bool, next: Bool, tint: Color) -> some View {
        GeometryReader { geometry in
            let x: CGFloat = offset.isMultiple(of: 2) ? 23 : 49
            let mid = geometry.size.height / 2
            Path { path in
                path.move(to: CGPoint(x: offset == 0 ? 23 : 36, y: 0))
                path.addQuadCurve(to: CGPoint(x: x, y: mid), control: CGPoint(x: x, y: mid * 0.55))
                if !last {
                    path.addQuadCurve(to: CGPoint(x: 36, y: geometry.size.height),
                                      control: CGPoint(x: x, y: mid * 1.5))
                }
            }
            .stroke(tint.opacity(0.34), style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [3, 6]))
            Circle()
                .fill(next ? tint : done ? tint.opacity(0.18) : Color.surface)
                .overlay { Circle().strokeBorder(tint.opacity(next ? 0.85 : 0.24), lineWidth: next ? 2.5 : 1) }
                .overlay {
                    Image(systemName: done ? "checkmark" : next ? "play.fill" : "lock.fill")
                        .font(.subheadline.weight(.heavy))
                        .foregroundStyle(next ? Color.canvas : done ? tint : .secondary)
                }
                .frame(width: next ? 45 : 39, height: next ? 45 : 39)
                .position(x: x, y: mid)
        }
        .frame(width: 69)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private func lessonRow(_ lesson: Lesson, done: Bool, next: Bool) -> some View {
        HStack(spacing: 6) {
            VStack(alignment: .leading, spacing: 4) {
                Text(lesson.title).font(.headline)
                Label(done ? "Completed · Replay" : next ? "Up next" : "Locked · Finish earlier lessons",
                      systemImage: done ? "checkmark.circle" : next ? "arrow.forward.circle" : "lock")
                    .font(.subheadline)
                    .foregroundStyle(next ? Color.fluent : .secondary)
            }
            Spacer(minLength: 0)
            if done || next {
                Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(Color.fluent)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 13)
        .frame(maxWidth: .infinity, minHeight: 57, alignment: .leading)
        .fluentSurface(radius: 16, accent: next ? .fluent : nil)
        .contentShape(Rectangle())
        .foregroundStyle(.primary)
        .accessibilityElement(children: .combine)
    }
}

struct LessonRoute: Hashable {
    private let id = UUID()
    let language: Language
    let lesson: Lesson
    let reviewExercises: [Exercise]?

    init(language: Language, lesson: Lesson, reviewExercises: [Exercise]? = nil) {
        self.language = language
        self.lesson = lesson
        self.reviewExercises = reviewExercises
    }

    static func == (lhs: Self, rhs: Self) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

struct LessonView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var inputFocused: Bool
    @Query private var savedAttempts: [LessonAttempt]
    @State private var milestoneText: String?
    @State private var order: [Int] = []
    @State private var matches: [String: String] = [:]
    @AppStorage("lessonDraftRevision") private var draftRevision = 0
    @State private var restoredDraft = false
    @State private var index = 0
    @State private var response = ""
    @State private var checked = false
    @State private var missedIDs: [String] = []
    @State private var earnedXP = 0
    @State private var complete = false
    @State private var saveFailed = false
    @State private var activeSince: ContinuousClock.Instant?
    @State private var activeDuration: Duration = .zero

    let language: Language
    let lesson: Lesson
    var reviewExercises: [Exercise]? = nil
    private var exercises: [Exercise] { reviewExercises ?? lesson.exercises }
    private var exercise: Exercise { exercises[index] }
    private var correct: Bool {
        switch exercise.kind {
        case .match: exercise.accepts(matches: matches)
        case .order: exercise.accepts(order.compactMap { exercise.tokens.indices.contains($0) ? exercise.tokens[$0] : nil }.joined(separator: " "))
        case .speaking: PhraseComparison(expected: exercise.answer, heard: response).isMatch
        default: exercise.accepts(response)
        }
    }
    private var canCheck: Bool {
        switch exercise.kind {
        case .match: matches.count == exercise.pairs.count
        case .order: order.count == exercise.tokens.count
        default: !response.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }

    var body: some View {
        ScrollViewReader { scroll in
            Page {
                if complete {
                    completionContent
                } else {
                    questionContent
                }
            }
            .onChange(of: index) { _, _ in scroll.scrollTo("lesson-top", anchor: .top) }
            .onChange(of: complete) { _, finished in
                if finished { scroll.scrollTo("lesson-top", anchor: .top) }
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.20), value: index)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.20), value: complete)
        .navigationTitle(lesson.title)
        .fluentInlineTitle()
        .onAppear {
            restoreDraft()
            updateTimer(isActive: scenePhase == .active)
        }
        .onChange(of: scenePhase) { _, phase in updateTimer(isActive: phase == .active) }
        .onDisappear { updateTimer(isActive: false) }
        .alert("Couldn’t save your lesson", isPresented: $saveFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Tap Finish lesson to try again.")
        }
    }

    @ViewBuilder private var completionContent: some View {
        HeroSurface(symbol: "") {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Lesson complete").font(.largeTitle.weight(.heavy)).fontDesign(.rounded)
                        .accessibilityAddTraits(.isHeader)
                    Text(lesson.title).font(.headline)
                }
                Spacer(minLength: 0)
                FluentCompanion(celebrate: true).frame(width: 71)
            }
            if reviewExercises == nil {
                Text(earnedXP == 0 ? "No new XP" : "+\(earnedXP) XP")
                    .font(.title.weight(.heavy)).fontDesign(.rounded)
                    .padding(.horizontal, 13).padding(.vertical, 6)
                    .background(.white.opacity(0.14), in: Capsule())
                    .accessibilityIdentifier("lesson-xp-award")
            }
        }
        .id("lesson-top")
        Panel(accent: .fluentMint) {
            Label("\(exercises.count - missedIDs.count) of \(exercises.count) correct", systemImage: "target")
                .font(.headline)
            ProgressTrack(fraction: Double(exercises.count - missedIDs.count) / Double(exercises.count), tint: .fluentMint)
            if !missedIDs.isEmpty {
                Text("Find missed questions in Practice.").foregroundStyle(.secondary)
            }
        }
        if let milestoneText {
            Panel(accent: .fluentGold) {
                Label(milestoneText, systemImage: "flag.checkered").font(.headline)
            }
        }
        PrimaryButton(title: "Done") { dismiss() }
    }

    @ViewBuilder private var questionContent: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("Question \(index + 1) of \(exercises.count)").font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
            ProgressTrack(fraction: Double(index + (checked ? 1 : 0)) / Double(exercises.count))
        }
        .id("lesson-top")
        Panel(accent: .fluent) {
            SymbolBadge(symbol: exercise.icon)
            Text(exercise.activityName).font(.caption.weight(.bold)).foregroundStyle(Color.fluent)
            Text(exercise.prompt).font(.title2.weight(.heavy)).fontDesign(.rounded)
                .accessibilityAddTraits(.isHeader)
            if exercise.kind == .listening {
                Text("Replay the recording as often as you need.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .id(exercise.id + "-prompt")
        .transition(reduceMotion ? .identity : .opacity)
        ExerciseInput(exercise: exercise, locale: language.voiceLocale, checked: checked,
                      response: $response, order: $order, matches: $matches, inputFocused: $inputFocused)
            .id(exercise.id)
        if checked {
            Panel(accent: correct ? .fluentMint : .fluentCoral) {
                Label(correct ? "Correct" : "Answer: \(exercise.answer)",
                      systemImage: correct ? "checkmark.circle.fill" : "lightbulb.fill")
                    .font(.headline).foregroundStyle(correct ? Color.fluentMint : .fluentCoral)
                Text(exercise.explanation)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("lesson-feedback")
            .transition(reduceMotion ? .identity : .opacity.combined(with: .offset(y: 5)))
            if !correct {
                if reviewExercises == nil {
                    Text("Retry for practice. Lesson XP uses your first answers.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Button("Try again") { retryExercise() }
                    .frame(minHeight: 44)
                    .buttonStyle(.bordered)
            }
            PrimaryButton(title: index + 1 == exercises.count ? "Finish lesson" : "Next question",
                          action: advance)
        } else {
            PrimaryButton(title: "Check answer", action: check).disabled(!canCheck)
        }
    }

    private func check() {
        guard !checked, canCheck else { return }
        inputFocused = false
        checked = true
        if !correct, !missedIDs.contains(exercise.id) { missedIDs.append(exercise.id) }
        persistDraft()
        let result = correct ? "Correct. " : "Answer: \(exercise.answer). "
        AccessibilityNotification.Announcement(result + exercise.explanation).post()
    }

    private func retryExercise() {
        checked = false
        response = ""
        order = []
        matches = [:]
        persistDraft()
    }

    private func restoreDraft() {
        guard !restoredDraft else { return }
        restoredDraft = true
        guard reviewExercises == nil, let draft = LessonDraft.load(lesson), lesson.exercises.indices.contains(draft.index) else { return }
        index = draft.index
        response = draft.response
        checked = draft.checked
        order = draft.order ?? []
        matches = draft.matches ?? [:]
        missedIDs = draft.missedIDs
        activeDuration = .seconds(draft.seconds)
    }

    private func persistDraft() {
        guard reviewExercises == nil else { return }
        let elapsed = activeSince.map { $0.duration(to: .now) } ?? .zero
        LessonDraft(index: index, response: response, checked: checked, missedIDs: missedIDs,
                    seconds: (activeDuration + elapsed).components.seconds, updated: .now,
                    order: order, matches: matches).save(lesson)
        draftRevision += 1
    }

    private func updateTimer(isActive: Bool) {
        if isActive, activeSince == nil, !complete {
            activeSince = .now
        } else if !isActive, let started = activeSince {
            activeDuration += started.duration(to: .now)
            activeSince = nil
        }
    }

    private func advance() {
        guard checked, !complete else { return }
        guard index + 1 == exercises.count else {
            index += 1
            response = ""
            order = []
            matches = [:]
            checked = false
            persistDraft()
            return
        }
        updateTimer(isActive: false)
        let milestone = reviewExercises == nil ? completionMilestone() : nil
        if let reviewExercises {
            do {
                for exercise in reviewExercises {
                    try recordReview(key: "mistake/\(lesson.id)/\(exercise.id)",
                                     remembered: !missedIDs.contains(exercise.id), in: context)
                }
            } catch {
                context.rollback()
                saveFailed = true
                return
            }
        } else {
            let attempt = LessonAttempt(language: language, lesson: lesson,
                                        seconds: Int(activeDuration.components.seconds), missedIDs: missedIDs)
            let languageID = language.id
            let lessonID = lesson.id
            let previousAttempts = FetchDescriptor<LessonAttempt>(predicate: #Predicate {
                $0.languageID == languageID && $0.lessonID == lessonID
            })
            do {
                let previousBest = try context.fetch(previousAttempts).map { $0.xp(for: lesson) }.max() ?? 0
                earnedXP = max(0, attempt.xp(for: lesson) - previousBest)
                context.insert(attempt)
            } catch {
                saveFailed = true
                updateTimer(isActive: scenePhase == .active)
                return
            }
        }
        if saveChanges(context, onFailure: { saveFailed = true }) {
            milestoneText = milestone
            complete = true
            if reviewExercises == nil {
                LessonDraft.remove(lesson)
                draftRevision += 1
            }
        } else {
            updateTimer(isActive: scenePhase == .active)
        }
    }

    private func completionMilestone() -> String? {
        let before = Set(savedAttempts.filter { $0.languageID == language.id }.map(\.lessonID))
        guard !before.contains(lesson.id) else { return nil }
        let after = before.union([lesson.id])
        if let unit = language.units.first(where: { $0.lessons.contains { $0.id == lesson.id } }),
           unit.lessons.allSatisfy({ after.contains($0.id) }) {
            return "Unit complete · \(unit.title)"
        }
        let previousPath = CourseProgress(lessons: language.lessons, completed: before)
        let nextPath = CourseProgress(lessons: language.lessons, completed: after)
        if previousPath.nextLessonID != nextPath.nextLessonID,
           let next = language.lessons.first(where: { $0.id == nextPath.nextLessonID }) {
            return "Unlocked · \(next.title)"
        }
        return nil
    }

}


struct LessonDraft: Codable {
    let index: Int
    let response: String
    let checked: Bool
    let missedIDs: [String]
    let seconds: Int64
    let updated: Date
    let order: [Int]?
    let matches: [String: String]?

    private static func key(_ lesson: Lesson) -> String {
        let key = "lesson-draft.v1.\(lesson.id)"
        #if DEBUG
        if let testID = UITestData.identifier { return "ui-test.\(testID).\(key)" }
        #endif
        return key
    }

    static func load(_ lesson: Lesson) -> Self? {
        guard let data = UserDefaults.standard.data(forKey: key(lesson)) else { return nil }
        return try? JSONDecoder().decode(Self.self, from: data)
    }

    func save(_ lesson: Lesson) {
        guard let data = try? JSONEncoder().encode(self) else { return }
        UserDefaults.standard.set(data, forKey: Self.key(lesson))
    }

    static func remove(_ lesson: Lesson) {
        UserDefaults.standard.removeObject(forKey: key(lesson))
    }
}

private struct ExerciseInput: View {
    let exercise: Exercise
    let locale: String?
    let checked: Bool
    @Binding var response: String
    @Binding var order: [Int]
    @Binding var matches: [String: String]
    let inputFocused: FocusState<Bool>.Binding

    @State private var audio = VoiceAudio()
    @State private var showListeningText = false
    @State private var choiceOrder: [String]?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let text = exercise.audioText, let locale {
                VoiceButton(title: audio.phase == .reference ? "Stop reference" : "Play reference",
                            icon: "speaker.wave.2") { audio.speak(text, locale: locale) }
                    .disabled(!audio.canSwitchExercise)
                if exercise.kind == .listening {
                    DisclosureGroup("Read the audio transcript", isExpanded: $showListeningText) {
                        Text(text).frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 8)
                    }
                } else if exercise.kind == .speaking, !checked {
                    RecordButton(audio: audio)
                    if let take = audio.lastTake {
                        VoiceButton(title: "Replay your recording", icon: "play.circle") { audio.replay(take) }
                            .disabled(!audio.canSwitchExercise)
                        VoiceButton(title: "Transcribe on device", icon: "text.bubble") {
                            Task { await audio.transcribe(take, locale: locale) }
                        }
                        .disabled(audio.phase != .idle)
                    }
                    Text("Review what was recognized or type the phrase if you can’t record.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                VoiceStatus(audio: audio)
            }
            switch exercise.kind {
            case .choice, .listening: choices
            case .order: orderInput
            case .match: matching
            case .blank, .translation, .speaking:
                TextField("Your answer", text: $response)
                    .font(.title3)
                    .padding(.horizontal, 16)
                    .frame(minHeight: 59)
                    .fluentSurface(radius: 18, accent: .fluent)
                    .fluentLiteralInput()
                    .focused(inputFocused)
                    .disabled(checked)
            }
        }
        .voiceLifecycle(audio)
        .onAppear { if choiceOrder == nil { choiceOrder = exercise.choices.shuffled() } }
        .onChange(of: audio.transcriptionRevision) { _, _ in
            if !checked, let text = audio.transcript { response = text }
        }
        .onChange(of: checked) { _, _ in audio.clear() }
    }

    private var choices: some View {
        ForEach(choiceOrder ?? exercise.choices, id: \.self) { choice in
            Button { response = choice } label: {
                HStack(spacing: 12) {
                    Image(systemName: response == choice ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(response == choice ? Color.fluent : .secondary)
                        .accessibilityHidden(true)
                    Text(choice).font(.headline)
                    Spacer(minLength: 0)
                }
                .foregroundStyle(.primary)
                .padding(.horizontal, 15)
                .frame(minHeight: 54)
                .fluentSurface(radius: 17, accent: response == choice ? .fluent : nil)
                .overlay {
                    if response == choice {
                        RoundedRectangle(cornerRadius: 17)
                            .strokeBorder(Color.fluent, lineWidth: 1.5)
                            .allowsHitTesting(false)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(PressFeedback())
            .accessibilityAddTraits(response == choice ? .isSelected : [])
            .disabled(checked)
        }
    }

    private var orderInput: some View {
        Panel(accent: .fluent) {
            Text(order.isEmpty ? "Tap words in order" :
                    order.compactMap { exercise.tokens.indices.contains($0) ? exercise.tokens[$0] : nil }.joined(separator: " "))
                .font(.headline)
            if !order.isEmpty && !checked {
                Button("Undo last word") { order.removeLast() }.frame(minHeight: 44)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 86), spacing: 6)], spacing: 6) {
                ForEach(exercise.tokens.indices, id: \.self) { index in
                    Button {
                        if !order.contains(index) { order.append(index) }
                    } label: {
                        Text(exercise.tokens[index]).frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.bordered)
                    .disabled(checked || order.contains(index))
                }
            }
        }
    }

    private var matching: some View {
        Panel {
            ForEach(exercise.pairs) { pair in
                VStack(alignment: .leading, spacing: 3) {
                    Label(pair.term, systemImage: "link").font(.headline)
                    Menu {
                        ForEach(exercise.pairs.map(\.meaning).sorted(), id: \.self) { meaning in
                            Button(meaning) { matches[pair.term] = meaning }
                                .disabled(matches.values.contains(meaning) && matches[pair.term] != meaning)
                        }
                        if matches[pair.term] != nil {
                            Button("Clear match") { matches[pair.term] = nil }
                        }
                    } label: {
                        Label(matches[pair.term] ?? "Choose a translation", systemImage: "chevron.up.chevron.down")
                            .padding(.horizontal, 11)
                            .frame(minHeight: 44)
                            .background(Color.fluent.opacity(0.10), in: RoundedRectangle(cornerRadius: 12))
                    }
                    .accessibilityIdentifier("match-\(pair.term)")
                    .accessibilityHint("Match for \(pair.term)")
                    .disabled(checked)
                }
            }
        }
    }
}

private extension Exercise {
    var activityName: String {
        switch kind {
        case .choice: "Pick an answer"
        case .blank: "Fill the gap"
        case .order: "Sentence builder"
        case .match: "Match the pairs"
        case .listening: "Listening"
        case .translation: "Translation"
        case .speaking: "Speaking"
        }
    }

    var icon: String {
        switch kind {
        case .choice: "checklist"
        case .blank: "pencil.and.outline"
        case .order: "text.line.first.and.arrowtriangle.forward"
        case .match: "link"
        case .listening: "headphones"
        case .translation: "character.bubble"
        case .speaking: "waveform"
        }
    }
}
