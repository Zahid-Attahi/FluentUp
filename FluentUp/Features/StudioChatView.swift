import SwiftUI
import SwiftData
import LearningCore

struct StudioChatView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var typing: Bool
    @State private var draft = ""
    @State private var audio = VoiceAudio()
    @State private var feedback: StudioDecision?
    @State private var feedbackRevision = 0
    @State private var showRestart = false
    @State private var saveFailed = false
    @State private var replyFailed = false
    @State private var responseTask: Task<Void, Never>?
    @State private var responseID: UUID?
    let record: ConversationStudioRecord
    let scenario: StudioScenario
    let partner: any StudioPartnerProvider

    private var progress: StudioProgress? { record.progress }

    var body: some View {
        VStack(spacing: 0) {
            if let progress {
                transcript(progress)
                if !record.complete && !progress.paused { composer(progress) }
            } else {
                ContentUnavailableView("Conversation unavailable", systemImage: "bubble.left.and.bubble.right",
                                       description: Text("Choose a new scenario to start again."))
            }
        }
        .background(Color.canvas)
        .navigationTitle("Studio conversation")
        .fluentInlineTitle()
        .toolbar {
            ToolbarItem {
                Menu("Session", systemImage: "ellipsis.circle") {
                    if let progress, !record.complete {
                        Button(progress.paused ? "Resume conversation" : "Pause conversation") { togglePause(progress) }
                    }
                    if !record.complete { Button("Restart conversation") { showRestart = true } }
                    Button("Exit conversation") { cancelResponse(); audio.clear(); dismiss() }
                }
                .accessibilityIdentifier("studio-session-menu")
            }
        }
        .onChange(of: audio.transcriptionRevision) { _, _ in
            if let text = audio.transcript { draft = text }
        }
        .onDisappear { cancelResponse() }
        .voiceLifecycle(audio)
        .confirmationDialog("Restart this conversation?", isPresented: $showRestart, titleVisibility: .visible) {
            Button("Restart conversation", role: .destructive) { restart() }
        } message: {
            Text("This replaces the saved turns for this session.")
        }
        .alert("Couldn’t save the conversation", isPresented: $saveFailed) { Button("OK", role: .cancel) {} }
        .alert("The partner couldn’t reply", isPresented: $replyFailed) { Button("OK", role: .cancel) {} } message: {
            Text("Your draft is still available to try again.")
        }
    }

    private func transcript(_ progress: StudioProgress) -> some View {
        ScrollViewReader { reader in
            Page {
                HeroSurface(symbol: scenario.icon) {
                    Label(scenario.partner, systemImage: "person.crop.circle.fill").font(.title2.bold())
                    Text(scenario.title).font(.headline)
                    Text("\(scenario.language.name) · \(progress.difficulty.title) · Offline scripted practice")
                        .font(.subheadline)
                }
                ProgressTrack(fraction: Double(progress.turns.count) / Double(scenario.rounds.count))
                    .accessibilityLabel("Completed turns")
                    .accessibilityValue("\(progress.turns.count) of \(scenario.rounds.count)")
                ForEach(progress.turns) { turn in
                    bubble(turn.prompt)
                    Panel(accent: .fluent) {
                        Text("Your reply").font(.caption.bold()).foregroundStyle(Color.fluent)
                        Text(turn.response).textSelection(.enabled)
                    }
                    bubble(turn.reply)
                }
                if record.complete {
                    Panel(accent: .fluentMint) {
                        Label("Conversation complete", systemImage: "checkmark.seal.fill").font(.title2.bold())
                        Text("\(progress.turns.count) exchanges saved for review.")
                    }
                    vocabulary
                } else if progress.paused {
                    PrimaryButton(title: "Resume conversation") { togglePause(progress) }
                } else if let prompt = scenario.prompt(at: progress.turns.count, difficulty: progress.difficulty) {
                    bubble(prompt)
                    support(progress)
                }
                Color.clear.frame(height: 1).id("studio-chat-end").accessibilityHidden(true)
            }
            .onChange(of: feedbackRevision) { reader.scrollTo("studio-chat-end", anchor: .bottom) }
            .onChange(of: progress.turns.count) {
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
                    reader.scrollTo("studio-chat-end", anchor: .bottom)
                }
            }
        }
    }

    private func bubble(_ text: String) -> some View {
        Panel(accent: .fluentMint) {
            Label(scenario.partner, systemImage: scenario.icon).font(.caption.bold()).foregroundStyle(Color.fluentMint)
            Text(text).textSelection(.enabled)
            if let locale = scenario.language.voiceLocale {
                let playing = audio.phase == .reference && audio.spokenText == text
                VoiceButton(title: playing ? "Stop partner" : "Play partner", icon: "speaker.wave.2") {
                    audio.speak(text, locale: locale)
                }
                .accessibilityHint(Text(text))
                .disabled(!audio.canSwitchExercise)
            }
        }
    }

    private var vocabulary: some View {
        Panel {
            SectionTitle("Useful vocabulary")
            ForEach(Array(record.vocabulary.enumerated()), id: \.offset) { _, item in Text(item) }
        }
    }

    @ViewBuilder private func support(_ progress: StudioProgress) -> some View {
        let round = scenario.rounds[progress.turns.count]
        if let feedback {
            Panel(accent: .fluentCoral) {
                switch feedback {
                case .correction(let note):
                    SectionTitle("Suggested improvement")
                    Text("You wrote: \(note.original)")
                    Text(note.improvement).font(.headline)
                    Text(note.explanation)
                    Text("Example: \(note.example)").font(.subheadline)
                    Button("Use suggested wording") { draft = note.improvement; self.feedback = nil; typing = true }
                        .frame(minHeight: 44)
                case .clarify:
                    Text(scenario.language == .spanish ? "¿Puedes decirlo de otra manera?" : "Could you say that another way?")
                        .font(.headline)
                    Text("This offline partner only recognizes certain replies for this question.")
                    if let sample = round.intents.first?.sample {
                        Text("Try: \(sample)").font(.subheadline)
                        Button("Use suggestion") { draft = sample; self.feedback = nil; typing = true }
                            .frame(minHeight: 44)
                    }
                case .supported: EmptyView()
                }
                Button("Try again") { self.feedback = nil; typing = true }.frame(minHeight: 44)
            }
        }
        if progress.difficulty == .beginner {
            Panel {
                SectionTitle("Suggested replies")
                ForEach(round.intents) { intent in
                    Button(intent.sample) { draft = intent.sample; feedback = nil }
                        .frame(minHeight: 44)
                        .disabled(!audio.canSwitchExercise)
                }
                Text(record.vocabulary.prefix(3).joined(separator: "  ·  "))
                    .font(.footnote).foregroundStyle(.secondary)
            }
        } else {
            DisclosureGroup("Vocabulary and reply hints") {
                vocabulary
                ForEach(round.intents) { Text($0.sample).padding(.vertical, 4) }
            }
            .frame(minHeight: 44)
        }
    }

    private func composer(_ progress: StudioProgress) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            if responseID != nil { ProgressView("Waiting for a reply") }
            VoiceStatus(audio: audio)
            if !typing, let take = audio.lastTake, let locale = scenario.language.voiceLocale {
                ViewThatFits(in: .horizontal) {
                    HStack { takeControls(take, locale: locale) }
                    VStack(alignment: .leading, spacing: 0) { takeControls(take, locale: locale) }
                }
            }
            TextField("Type or edit a response", text: $draft, axis: .vertical)
                .lineLimit(1...3)
                .focused($typing)
                .padding(9)
                .fluentSurface(radius: 14)
                .disabled(!audio.canSwitchExercise || responseID != nil)
                .accessibilityIdentifier("studio-draft")
            ViewThatFits(in: .horizontal) {
                HStack { sendControls(progress) }
                VStack(alignment: .leading) { sendControls(progress) }
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 8)
        .frame(maxWidth: FluentLayout.contentWidth)
        .frame(maxWidth: .infinity)
        .background(.regularMaterial)
    }

    @ViewBuilder private func takeControls(_ take: VoiceAudio.Take, locale: String) -> some View {
        VoiceButton(title: audio.phase == .replay ? "Stop replay" : "Replay my recording", icon: "play.circle") { audio.replay(take) }
            .disabled(!audio.canSwitchExercise)
        VoiceButton(title: "Transcribe on device", icon: "text.bubble") {
            Task { await audio.transcribe(take, locale: locale) }
        }
        .disabled(audio.phase != .idle)
    }

    @ViewBuilder private func sendControls(_ progress: StudioProgress) -> some View {
        if typing {
            #if os(macOS)
            Button("Done editing") { typing = false }
                .frame(minHeight: 44)
            #else
            Button("Hide keyboard") { typing = false }
                .frame(minHeight: 44)
            #endif
        } else {
            RecordButton(audio: audio).disabled(responseID != nil)
        }
        Button("Submit response") { submit(progress) }
            .buttonStyle(.bordered)
            .frame(minHeight: 44)
            .fixedSize(horizontal: true, vertical: false)
            .disabled(!audio.canSwitchExercise || responseID != nil || draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                      draft.utf8.count > ConversationRequest.maxTextBytes)
    }

    private func submit(_ progress: StudioProgress) {
        guard responseID == nil else { return }
        let text = draft
        let id = UUID()
        responseID = id
        typing = false
        audio.stopPlayback()
        responseTask = Task { @MainActor in
            defer {
                if responseID == id {
                    responseID = nil
                    responseTask = nil
                }
            }
            do {
                let decision = try await partner.respond(to: text, progress: progress, scenario: scenario)
                guard !Task.isCancelled, responseID == id else { return }
                guard record.progress == progress else { saveFailed = true; return }
                var next = progress
                let result = next.apply(decision, to: text, in: scenario)
                switch result {
                case .supported:
                    if save(next) { draft = ""; feedback = nil; audio.clear() }
                case .correction, .clarify:
                    feedback = result
                    feedbackRevision += 1
                }
            } catch {
                if !Task.isCancelled, responseID == id { replyFailed = true }
            }
        }
    }

    private func cancelResponse() {
        responseTask?.cancel()
        responseTask = nil
        responseID = nil
    }

    private func togglePause(_ progress: StudioProgress) {
        cancelResponse()
        var next = progress
        next.setPaused(!progress.paused)
        if save(next) { typing = false; audio.clear() }
    }

    private func restart() {
        cancelResponse()
        if save(StudioProgress(scenario: scenario, difficulty: progress?.difficulty ?? .beginner)) {
            draft = ""; feedback = nil; typing = false; audio.clear()
        }
    }

    @discardableResult private func save(_ progress: StudioProgress) -> Bool {
        do {
            try record.checkpoint(progress, for: scenario, in: context)
            return true
        } catch {
            saveFailed = true
            return false
        }
    }
}
