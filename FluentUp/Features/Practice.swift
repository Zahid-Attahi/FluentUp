import SwiftUI
import SwiftData
import LearningCore

struct PracticeView: View {
    @Query(sort: \LessonAttempt.finishedAt, order: .reverse) private var attempts: [LessonAttempt]
    @Query private var reviews: [StudyReview]
    @Query private var performance: [VocabularyPerformance]
    @Environment(\.calendar) private var calendar
    @State private var lessonRoute: LessonRoute?
    @State private var deck: FlashcardDeck?
    let profile: GuestProfile

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { timeline in
            let now = timeline.date
            let vocabulary = VocabularyOverview(language: profile.language, reviews: reviews,
                                                performance: performance, now: now, calendar: calendar)
            let cards = vocabulary.due
            let mistakes = dueMistakes(for: profile.language, attempts: attempts, reviews: reviews, now: now)
            Page {
                PageHeading(title: "Practice", detail: "Review vocabulary and revisit missed questions.")
                HeroSurface(symbol: "rectangle.on.rectangle.angled", accent: Color(red: 0.63, green: 0.90, blue: 0.78)) {
                    Label("Spaced review", systemImage: "clock.arrow.circlepath").font(.title2.weight(.heavy)).fontDesign(.rounded)
                    Text("\(cards.count) flashcards due · \(mistakes.reduce(0) { $0 + $1.1.count }) questions due")
                        .font(.headline)
                }
                if !cards.isEmpty {
                    Button {
                        deck = FlashcardDeck(cards: cards, language: profile.language)
                    } label: {
                        FeatureTile(title: "Vocabulary flashcards", detail: "\(cards.count) ready to review",
                                    symbol: "rectangle.on.rectangle", tint: .fluentMint)
                    }
                    .buttonStyle(PressFeedback())
                } else {
                    Panel(accent: .fluentMint) {
                        Label("Flashcards caught up", systemImage: "checkmark.seal").font(.headline)
                        Text("Cards return when their review is due.").foregroundStyle(.secondary)
                    }
                }
                Panel {
                    SectionTitle("Vocabulary progress")
                    LabeledContent("Mastered", value: "\(vocabulary.masteredCount) of \(profile.language.flashcards.count)")
                    LabeledContent("Review streak", value: "\(vocabulary.reviewStreak) days")
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("vocabulary-review-streak")
                    LabeledContent("Previously reviewed and due", value: vocabulary.reviewedDueCount.formatted())
                    if !vocabulary.difficult.isEmpty {
                        DisclosureGroup("Difficult words · \(vocabulary.difficult.count)") {
                            wordList(vocabulary.difficult)
                        }
                    }
                    if !vocabulary.recent.isEmpty {
                        DisclosureGroup("Learned in the last 7 days · \(vocabulary.recent.count)") {
                            wordList(vocabulary.recent)
                        }
                    }
                }
                DisclosureGroup("How spaced review works") {
                    Text("A miss resets the interval to 10 minutes. Successful reviews grow the interval to 1, 3, 7, 14, then 30 days. A word is mastered at the 14-day stage and difficult after two misses.")
                        .font(.subheadline).foregroundStyle(.secondary).padding(.vertical, 5)
                }
                .frame(minHeight: 44)
                SectionTitle("Review your mistakes")
                if mistakes.isEmpty {
                    Panel(accent: .fluentMint) {
                        SymbolBadge(symbol: "checkmark.seal.fill", tint: .fluentMint)
                        Text("No questions due").font(.headline)
                        Text("Questions from your latest lesson attempts appear here when they’re ready for a retry.")
                            .foregroundStyle(.secondary)
                    }
                }
                ForEach(mistakes, id: \.0.id) { lesson, exercises in
                    Panel {
                        Text(lesson.title).font(.headline)
                        Text("\(exercises.count) questions to retry").foregroundStyle(.secondary)
                        Button("Retry missed questions") {
                            lessonRoute = LessonRoute(language: profile.language, lesson: lesson, reviewExercises: exercises)
                        }
                        .frame(minHeight: 44)
                    }
                }
                if let challenge = profile.language.pronunciationPrompts.first(where: { prompt in
                    !reviews.contains { $0.key == "pronunciation/\(profile.languageID)/\(prompt.id)" }
                }) ?? profile.language.pronunciationPrompts.first {
                    SectionTitle("Featured pronunciation")
                    NavigationLink {
                        PronunciationView(language: profile.language, promptID: challenge.id)
                    } label: {
                        FeatureTile(title: "Pronunciation coach", detail: challenge.topic,
                                    symbol: "waveform", tint: .fluentCoral)
                    }
                    .buttonStyle(PressFeedback())
                }
            }
        }
        .navigationTitle("Practice")
        .fluentRootNavigation()
        .navigationDestination(item: $lessonRoute) { route in
            LessonView(language: route.language, lesson: route.lesson, reviewExercises: route.reviewExercises)
        }
        .navigationDestination(item: $deck) { route in
            FlashcardView(cards: route.cards, language: route.language)
        }
    }

    private func wordList(_ cards: [VocabularyCard]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(cards) { card in
                LabeledContent(card.front, value: card.back)
                    .font(.subheadline)
            }
        }
        .padding(.vertical, 8)
    }
}

private struct FlashcardDeck: Hashable {
    private let id = UUID()
    let cards: [VocabularyCard]
    let language: Language

    static func == (lhs: Self, rhs: Self) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

struct FlashcardView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var index = 0
    @State private var revealed = false
    @State private var saveFailed = false
    @State private var typedAnswer = ""
    @State private var typedResult: Bool?
    let cards: [VocabularyCard]
    let language: Language

    var body: some View {
        Page {
            if cards.indices.contains(index) {
                let card = cards[index]
                Text("Card \(index + 1) of \(cards.count)").font(.subheadline.weight(.semibold))
                ProgressTrack(fraction: Double(index) / Double(cards.count), tint: .fluentMint)
                FlashcardFace(card: card, angle: revealed ? 180 : 0)
                    .id(card.id)
                if let typedResult {
                    Panel(accent: typedResult ? .fluentMint : .fluentCoral) {
                        Label(typedResult ? "Correct translation" : "Review this translation",
                              systemImage: typedResult ? "checkmark.circle" : "arrow.counterclockwise")
                            .font(.headline)
                        Text("\(card.front) means \(card.back).")
                    }
                    PrimaryButton(title: "Save review") { rate(card, remembered: typedResult) }
                } else if revealed {
                    PrimaryButton(title: "Remembered") { rate(card, remembered: true) }
                    Button("Again in 10 minutes") { rate(card, remembered: false) }.frame(minHeight: 44)
                } else {
                    TextField("Type the translation", text: $typedAnswer)
                        .fluentLiteralInput()
                        .textFieldStyle(.roundedBorder)
                        .frame(minHeight: 44)
                    Button("Check translation") {
                        typedResult = VocabularyRecall.accepts(typedAnswer, expected: card.back)
                        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.3)) { revealed = true }
                    }
                    .frame(minHeight: 44)
                    .disabled(typedAnswer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    PrimaryButton(title: "Show translation") {
                        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.43)) { revealed = true }
                    }
                }
            } else {
                HeroSurface(symbol: "sparkles", accent: Color(red: 0.61, green: 0.89, blue: 0.80)) {
                    Text("Review complete").font(.largeTitle.weight(.heavy)).fontDesign(.rounded)
                    Text("\(cards.count) cards reviewed").font(.headline)
                }
            }
        }
        .navigationTitle("Flashcards")
        .alert("Couldn’t save this review", isPresented: $saveFailed) { Button("OK", role: .cancel) {} }
    }

    private func rate(_ card: VocabularyCard, remembered: Bool) {
        guard revealed, cards.indices.contains(index), cards[index].id == card.id else { return }
        do {
            try saveVocabularyReview(card: card, language: language, remembered: remembered, in: context)
            index += 1
            revealed = false
            typedAnswer = ""
            typedResult = nil
        } catch {
            saveFailed = true
        }
    }
}

private struct FlashcardFace: View, Animatable {
    let card: VocabularyCard
    var angle: Double
    var animatableData: Double {
        get { angle }
        set { angle = newValue }
    }

    var body: some View {
        let back = angle >= 90
        VStack(alignment: .leading, spacing: 13) {
            SymbolBadge(symbol: back ? "checkmark.bubble" : "text.book.closed.fill",
                        tint: back ? .fluentMint : .fluent)
            Text(back ? "Translation" : "Vocabulary").font(.subheadline.weight(.bold))
                .foregroundStyle(back ? Color.fluentMint : Color.fluent)
            Text(back ? card.back : card.front)
                .font(.largeTitle.weight(.heavy)).fontDesign(.rounded)
                .accessibilityAddTraits(.isHeader)
            if back { Text(card.front).font(.headline).foregroundStyle(.secondary) }
        }
        .frame(maxWidth: .infinity, minHeight: 235, alignment: .leading)
        .padding(20)
        .fluentSurface(radius: 29, accent: back ? .fluentMint : .fluent)
        .rotation3DEffect(.degrees(back ? angle - 180 : angle), axis: (x: 0, y: 1, z: 0), perspective: 0.36)
    }
}
