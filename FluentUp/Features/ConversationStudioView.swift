import SwiftUI
import SwiftData
import LearningCore

struct ConversationStudioView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \ConversationStudioRecord.updatedAt, order: .reverse)
    private var records: [ConversationStudioRecord]
    @State private var language: Language
    @State private var difficulty = ConversationDifficulty.beginner
    @State private var session: ConversationStudioRecord?
    @State private var problem = false
    @State private var confirmDelete = false
    @State private var showHistory = false

    private let partner: any StudioPartnerProvider

    init(language: Language, partner: any StudioPartnerProvider = OfflineStudioPartner()) {
        self.partner = partner
        _language = State(initialValue: language == .spanish ? .spanish : .english)
    }

    private var catalog: [StudioScenario] { StudioCatalog.scenarios(for: language) }
    private var history: [ConversationStudioRecord] { records.filter { $0.languageID == language.id } }

    var body: some View {
        Page(loadsLazily: true) {
            PageHeading(title: "Conversation Studio", detail: "Practice with scripted partners offline.")
            Panel(accent: .fluent) {
                Picker("Language", selection: $language) {
                    Text("English").tag(Language.english)
                    Text("Spanish").tag(Language.spanish)
                }.frame(minHeight: 44)
                Picker("Difficulty", selection: $difficulty) {
                    ForEach(ConversationDifficulty.allCases) { Text($0.title).tag($0) }
                }
                .frame(minHeight: 44)
                .accessibilityIdentifier("studio-difficulty")
                Text(difficultyDetail).font(.subheadline).foregroundStyle(.secondary)
            }
            if let unfinished = history.first(where: { !$0.complete }), let scenario = scenario(for: unfinished) {
                Button { session = unfinished } label: {
                    FeatureTile(title: "Resume conversation", detail: scenario.title, symbol: "play.circle", tint: .fluentMint)
                }
                .buttonStyle(PressFeedback())
                .accessibilityIdentifier("studio-resume")
            }
            Button("Conversation history") { showHistory = true }
                .frame(minHeight: 44)
                .accessibilityIdentifier("studio-history")
            SectionTitle("Choose a partner")
            ForEach(catalog) { scenario in
                Button { start(scenario) } label: {
                    FeatureTile(title: scenario.title, detail: scenario.partner, symbol: scenario.icon)
                }
                .buttonStyle(PressFeedback())
                .accessibilityIdentifier("studio-scenario-\(scenario.slug)")
            }
        }
        .navigationTitle("Conversation Studio")
        .fluentInlineTitle()
        .navigationDestination(item: $session) { record in
            if let scenario = StudioCatalog.scenarios(for: Language(rawValue: record.languageID) ?? .english)
                .first(where: { $0.id == record.scenarioID }) {
                StudioChatView(record: record, scenario: scenario, partner: partner)
            }
        }
        .navigationDestination(isPresented: $showHistory) {
            Page(loadsLazily: true) {
                PageHeading(title: "Conversation history", detail: language.name)
                if history.isEmpty {
                    ContentUnavailableView("No saved conversations", systemImage: "bubble.left.and.bubble.right",
                                           description: Text("Start a conversation to build a practice history."))
                } else {
                    ForEach(history) { record in
                        if let scenario = scenario(for: record), let progress = record.progress {
                            NavigationLink {
                                StudioChatView(record: record, scenario: scenario, partner: partner)
                            } label: {
                                Panel {
                                    Text(scenario.title).font(.headline).foregroundStyle(.primary)
                                    Text("\(progress.difficulty.title) · \(record.complete ? "Complete" : "In progress")")
                                        .font(.subheadline).foregroundStyle(.secondary)
                                    Text(record.updatedAt, format: .dateTime.month().day().year()).font(.caption)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(PressFeedback())
                        }
                    }
                    Button("Delete \(language.name) history", role: .destructive) { confirmDelete = true }
                        .frame(minHeight: 44)
                }
            }
            .navigationTitle("Conversation history")
            .fluentInlineTitle()
            .confirmationDialog("Delete \(language.name) conversation history?", isPresented: $confirmDelete,
                                titleVisibility: .visible) {
                Button("Delete history", role: .destructive) {
                    do { try ConversationStudioRecord.delete(for: language, in: context) } catch { problem = true }
                }
            } message: {
                Text("This removes completed and unfinished Studio conversations for this language.")
            }
        }
        .alert("Couldn’t update conversation history", isPresented: $problem) {
            Button("OK", role: .cancel) {}
        }
    }

    private var difficultyDetail: String {
        switch difficulty {
        case .beginner: "Short questions, suggested replies, and vocabulary hints."
        case .intermediate: "More natural questions. Open the hints when you need them."
        case .advanced: "Open-ended prompts with limited supported topics. Ask for a suggestion if your response doesn’t match."
        }
    }

    private func scenario(for record: ConversationStudioRecord) -> StudioScenario? {
        catalog.first { $0.id == record.scenarioID }
    }

    private func start(_ scenario: StudioScenario) {
        do {
            let record = try ConversationStudioRecord(scenario: scenario, difficulty: difficulty)
            context.insert(record)
            try context.save()
            session = record
        } catch {
            context.rollback()
            problem = true
        }
    }
}
