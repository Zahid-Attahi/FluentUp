import SwiftData
import SwiftUI
import LearningCore

struct ShadowingStudio: View {
    @Query(sort: \SpeakingSession.completedAt, order: .reverse) private var sessions: [SpeakingSession]
    @State private var skill: SpeakingPrompt.Kind
    @State private var language: Language
    @State private var difficulty: Level?
    @State private var topic: String?
    let initialKind: SpeakingPrompt.Kind

    init(language: Language, kind: SpeakingPrompt.Kind = .shadowing) {
        initialKind = kind
        _skill = State(initialValue: kind)
        _language = State(initialValue: language.voiceLocale == nil ? .english : language)
    }

    private var activeLanguage: Language { skill == .shadowing ? language : .english }
    private var catalog: [SpeakingPrompt] { SpeakingCatalog.prompts(for: activeLanguage, kind: skill) }

    var body: some View {
        Page(loadsLazily: true) {
            PageHeading(title: initialKind.title, detail: "Listen, repeat, and compare. Progress stays on this device.")
            Panel(accent: .fluent) {
                Picker("Practice type", selection: $skill) {
                    ForEach(SpeakingPrompt.Kind.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                .frame(minHeight: 44)
                if skill == .shadowing {
                    Picker("Practice language", selection: $language) {
                        ForEach(Language.available) { Text($0.name).tag($0) }
                    }
                    .frame(minHeight: 44)
                    Picker("Difficulty", selection: $difficulty) {
                        Text("All levels").tag(nil as Level?)
                        Text("A1").tag(Level.a1 as Level?)
                        Text("A2").tag(Level.a2 as Level?)
                    }
                    .frame(minHeight: 44)
                    Picker("Topic", selection: $topic) {
                        Text("All topics").tag(nil as String?)
                        ForEach(Set(catalog.map(\.topic)).sorted(), id: \.self) { Text($0).tag($0 as String?) }
                    }
                    .frame(minHeight: 44)
                } else if skill == .pronunciation {
                    Text("American English has many accents. Practice for clarity and keep the way you speak your own.")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
            }
            let available = catalog.filter { (difficulty == nil || $0.level == difficulty) && (topic == nil || $0.topic == topic) }
            if let next = SpeakingRecommendation.next(language: activeLanguage, prompts: available,
                                                      history: sessions.compactMap(\.activity)) {
                SectionTitle("Suggested practice")
                NavigationLink {
                    SpeakingExerciseView(prompt: next)
                } label: {
                    FeatureTile(title: next.topic, detail: next.text, symbol: "arrow.clockwise", tint: .fluentMint)
                }
                .buttonStyle(PressFeedback())
                .accessibilityIdentifier("speaking-suggestion")
            }
            NavigationLink {
                SpeakingHistoryView(language: activeLanguage)
            } label: {
                Label("Speaking history", systemImage: "clock.arrow.circlepath")
                    .frame(minHeight: 44)
            }
            .accessibilityIdentifier("speaking-history")
            SectionTitle(skill == .shadowing ? "Phrases and sentences" : "Practice library")
            if available.isEmpty {
                ContentUnavailableView("No exercises match", systemImage: "waveform",
                                       description: Text("Choose a different topic or level."))
            }
            ForEach(available) { prompt in
                NavigationLink {
                    SpeakingExerciseView(prompt: prompt)
                } label: {
                    Panel {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(skill == .shadowing ? prompt.text : prompt.topic)
                                .font(.headline).foregroundStyle(.primary)
                            Text(skill == .shadowing
                                 ? "\(prompt.topic) · \(prompt.level.label) · \(prompt.length)"
                                 : prompt.challenge ?? prompt.text)
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    }
                    .contentShape(Rectangle())
                    .accessibilityElement(children: .combine)
                }
                .buttonStyle(PressFeedback())
                .accessibilityIdentifier(prompt.id)
            }
        }
        .navigationTitle(initialKind.title)
        .fluentInlineTitle()
        .onChange(of: skill) { _, _ in resetFilters() }
        .onChange(of: language) { _, _ in resetFilters() }
    }

    private func resetFilters() {
        difficulty = nil
        topic = nil
    }
}

private struct SpeakingHistoryView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \SpeakingSession.completedAt, order: .reverse) private var sessions: [SpeakingSession]
    @State private var confirmDelete = false
    @State private var deleteFailed = false
    let language: Language

    var body: some View {
        let local = sessions.filter { $0.languageID == language.id }
        let prompts = SpeakingPrompt.Kind.allCases.flatMap { SpeakingCatalog.prompts(for: language, kind: $0) }
        let promptsByID = Dictionary(uniqueKeysWithValues: prompts.map { ($0.id, $0) })
        Page(loadsLazily: true) {
            PageHeading(title: "Speaking history", detail: language.name)
            if local.isEmpty {
                ContentUnavailableView("No saved sessions", systemImage: "waveform",
                                       description: Text("Save a practice session to see it here."))
            } else {
                Panel {
                    LabeledContent("Sessions", value: local.count.formatted())
                    LabeledContent("Phrases practiced", value: Set(local.map(\.promptID)).count.formatted())
                    LabeledContent("Challenges completed", value: Set(local.filter { $0.kind == SpeakingPrompt.Kind.challenge.rawValue }.map(\.promptID)).count.formatted())
                    Button("Delete \(language.name) speaking history", role: .destructive) { confirmDelete = true }
                        .frame(minHeight: 44)
                }
                ForEach(local) { session in
                    Panel {
                        Text(session.topic).font(.headline)
                        if let prompt = promptsByID[session.promptID] {
                            Text(prompt.text).font(.subheadline).foregroundStyle(.secondary)
                            NavigationLink("Practice this again") { SpeakingExerciseView(prompt: prompt) }
                                .frame(minHeight: 44)
                        }
                        Text(session.completedAt, format: .dateTime.month().day().year())
                            .font(.subheadline)
                        Label(session.needsFollowUp ? "Worth another listen" : "Practiced",
                              systemImage: session.needsFollowUp ? "arrow.clockwise" : "checkmark.circle")
                        Text("\(session.retries) retries").font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        }
        .navigationTitle("Speaking history")
        .fluentInlineTitle()
        .confirmationDialog("Delete \(language.name) speaking history?", isPresented: $confirmDelete,
                            titleVisibility: .visible) {
            Button("Delete speaking history", role: .destructive) {
                do { try SpeakingSession.delete(for: language, in: context) } catch { deleteFailed = true }
            }
        } message: {
            Text("This removes saved speaking sessions for this language.")
        }
        .alert("Couldn’t delete speaking history", isPresented: $deleteFailed) {
            Button("OK", role: .cancel) {}
        }
    }
}
