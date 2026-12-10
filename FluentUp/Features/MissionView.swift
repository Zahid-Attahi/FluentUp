import SwiftUI
import SwiftData
import LearningCore

struct MissionLibraryView: View {
    @Query private var records: [MissionRecord]
    let language: Language

    var body: some View {
        let missions = MissionCatalog.missions(for: language)
        let recordsByID = Dictionary(uniqueKeysWithValues: records.map { ($0.missionID, $0) })
        let completedCount = missions.filter { recordsByID[$0.id]?.completedAt != nil }.count

        Page(loadsLazily: true) {
            PageHeading(title: "Real-Life Missions", detail: "\(language.name) · \(completedCount) of \(missions.count) completed")
            if missions.isEmpty {
                ContentUnavailableView("Missions unavailable", systemImage: "map",
                                       description: Text("Choose the English or Spanish course to start."))
            }
            ForEach(missions) { mission in
                let record = recordsByID[mission.id]
                NavigationLink {
                    MissionView(mission: mission)
                } label: {
                    Panel(accent: record?.completedAt == nil ? .fluent : .fluentMint) {
                        HStack(alignment: .top, spacing: 12) {
                            SymbolBadge(symbol: mission.symbol)
                            VStack(alignment: .leading, spacing: 5) {
                                Text(mission.title).font(.headline).foregroundStyle(.primary)
                                Text(mission.objective).font(.subheadline).foregroundStyle(.secondary)
                                Text(status(for: record, level: mission.level)).font(.caption.weight(.semibold))
                                    .foregroundStyle(Color.fluent)
                            }
                            Spacer(minLength: 0)
                        }
                        .frame(minHeight: 44, alignment: .leading)
                    }
                    .contentShape(Rectangle())
                    .accessibilityElement(children: .combine)
                }
                .buttonStyle(PressFeedback())
                .accessibilityIdentifier("mission-\(mission.slug)")
            }
            if completedCount > 0 {
                SectionTitle("Mission history")
                ForEach(records.filter { $0.languageID == language.id && $0.completedAt != nil }
                    .sorted { ($0.completedAt ?? .distantPast) > ($1.completedAt ?? .distantPast) }) { record in
                    if let mission = missions.first(where: { $0.id == record.missionID }), let date = record.completedAt {
                        Panel {
                            Text(mission.title).font(.headline)
                            Text(date, format: .dateTime.month().day().year()).font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle("Real-Life Missions")
        .fluentInlineTitle()
    }

    private func status(for record: MissionRecord?, level: Level) -> String {
        let state = record?.completedAt != nil ? "Completed" : record == nil ? "Ready to start" : "In progress"
        return "\(level.label) · \(state)"
    }
}

struct MissionView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var progress = MissionProgress()
    @State private var feedback: Mission.Option?
    @State private var displayedTurn: Mission.Turn?
    @State private var displayedStep = MissionProgress.Step.preparation
    @State private var choices: [Mission.Option] = []
    @State private var audio = VoiceAudio()
    @State private var loaded = false
    @State private var replaying = false
    @State private var saveFailed = false
    @State private var rewardEarned = 0
    let mission: Mission

    var body: some View {
        ScrollViewReader { reader in
            Page {
                PageHeading(title: mission.title, detail: "\(mission.language.name) · \(mission.level.label) · Offline")
                    .id("mission-top")
                if loaded {
                    if displayedTurn != nil {
                        dialogue
                    } else if progress.step == .completed {
                        completion
                    } else if progress.step == .preparation {
                        preparation
                    }
                }
            }
            .onChange(of: displayedStep) { _, _ in reader.scrollTo("mission-top", anchor: .top) }
            .onChange(of: feedback?.id) { _, id in
                if id != nil { reader.scrollTo("mission-feedback", anchor: .bottom) }
            }
        }
        .navigationTitle("Mission")
        .fluentInlineTitle()
        .task { load() }
        .voiceLifecycle(audio)
        .alert("Couldn’t save mission progress", isPresented: $saveFailed) {
            Button("Reload progress") { load(force: true) }
            Button("Close", role: .cancel) {}
        } message: {
            Text("Your last saved turn can be restored.")
        }
    }

    private var preparation: some View {
        Group {
            HeroSurface(symbol: mission.symbol) {
                Text(mission.introduction).font(.title2.weight(.bold))
                Label(mission.objective, systemImage: "target").font(.subheadline)
            }
            Panel(accent: .fluentMint) {
                SectionTitle("Useful vocabulary")
                ForEach(mission.vocabulary) { word in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(word.term).font(.headline)
                        Text(word.meaning).font(.subheadline).foregroundStyle(.secondary)
                    }
                }
            }
            PrimaryButton(title: "Begin mission") {
                var next = progress
                next.begin()
                if save(next) { showTurn() }
            }
        }
    }

    @ViewBuilder private var dialogue: some View {
        if let turn = displayedTurn {
            Panel {
                Text(feedback == nil ? "Turn \(progress.completedTurns + 1) of 3" : "Dialogue feedback")
                    .font(.subheadline.weight(.semibold))
                ProgressTrack(fraction: Double(progress.completedTurns) / 3)
            }
            Panel(accent: .fluentMint) {
                Label(isInstruction(turn) ? "Your objective" : mission.character,
                      systemImage: isInstruction(turn) ? "target" : mission.symbol).font(.subheadline.bold())
                Text(turn.prompt).font(.title3.weight(.semibold))
                if let locale = mission.language.voiceLocale, !isInstruction(turn) {
                    VoiceButton(title: audio.phase == .reference ? "Stop reference" : "Play reference", icon: "speaker.wave.2") {
                        audio.speak(turn.prompt, locale: locale)
                    }
                    VoiceStatus(audio: audio)
                }
            }
            if let feedback {
                feedbackPanel(feedback, for: turn)
            } else {
                SectionTitle(isInstruction(turn) ? "Final challenge" : "How do you respond?")
                ForEach(choices) { option in
                    Button { respond(option.id) } label: {
                        Text(option.text)
                            .foregroundStyle(.primary)
                            .frame(maxWidth: .infinity, minHeight: 50, alignment: .leading)
                            .padding(.horizontal, 14)
                            .fluentSurface(radius: 17, accent: .fluent)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PressFeedback())
                    .accessibilityIdentifier("mission-option-\(option.id)")
                }
            }
        }
    }

    private func feedbackPanel(_ choice: Mission.Option, for turn: Mission.Turn) -> some View {
        Panel(accent: choice.accepts ? .fluentMint : .fluentCoral) {
            Label(choice.accepts ? "That works" : "Try a different reply",
                  systemImage: choice.accepts ? "checkmark.circle" : "arrow.counterclockwise").font(.headline)
            Text(choice.text).font(.subheadline)
            if !choice.explanation.isEmpty { Text(choice.explanation) }
            if !choice.accepts, let example = turn.options.first(where: \.accepts) {
                Text("You could say: \(example.text)").font(.subheadline.weight(.semibold))
            }
            PrimaryButton(title: choice.accepts ? "Continue" : "Try again") {
                updatePresentation {
                    feedback = nil
                    if choice.accepts { showTurn() }
                }
            }
        }
        .id("mission-feedback")
        .transition(reduceMotion ? .identity : .opacity)
    }

    private var completion: some View {
        Group {
            HeroSurface(symbol: "checkmark.seal") {
                HStack {
                    Text("Mission complete").font(.largeTitle.bold())
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 0)
                    FluentCompanion(celebrate: true).frame(width: 62)
                }
                Text(mission.objective).font(.subheadline)
                if rewardEarned > 0 {
                    Label("+\(rewardEarned) XP", systemImage: "sparkle").font(.title2.bold())
                        .accessibilityIdentifier("mission-xp")
                } else {
                    Text("Completion saved").font(.headline)
                }
            }
            Panel {
                Label("3 dialogue turns completed", systemImage: "bubble.left.and.bubble.right")
                Label(progress.corrections == 0 ? "No corrections needed" : "\(progress.corrections) replies retried",
                      systemImage: "arrow.counterclockwise")
            }
            Button("Replay mission") {
                replaying = true
                rewardEarned = 0
                progress = MissionProgress()
                showTurn()
            }
            .frame(minHeight: 44)
        }
    }

    private func isInstruction(_ turn: Mission.Turn) -> Bool { turn.prompt == mission.challenge.prompt }

    private func updatePresentation(_ action: () -> Void) {
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.18), action)
    }

    private func load(force: Bool = false) {
        guard force || !loaded else { return }
        do {
            let id = mission.id
            let record = try context.fetch(FetchDescriptor<MissionRecord>(predicate: #Predicate { $0.missionID == id })).first
            if let restored = record?.progress, restored.isValid(for: mission) { progress = restored }
            feedback = nil
            loaded = true
            showTurn()
        } catch { saveFailed = true }
    }

    private func showTurn() {
        audio.clear()
        displayedStep = progress.step
        displayedTurn = mission.turn(for: progress)
        choices = displayedTurn?.options.shuffled() ?? []
    }

    private func save(_ next: MissionProgress) -> Bool {
        do {
            if !replaying {
                try MissionRecord.checkpoint(next, replacing: progress, for: mission, in: context)
                rewardEarned = next.reward
            }
            progress = next
            return true
        } catch {
            saveFailed = true
            return false
        }
    }

    private func respond(_ id: String) {
        guard feedback == nil else { return }
        var next = progress
        guard let result = next.respond(id, in: mission), save(next) else { return }
        audio.clear()
        updatePresentation { feedback = result }
        AccessibilityNotification.Announcement(result.explanation.isEmpty ? result.text : result.explanation).post()
    }
}
