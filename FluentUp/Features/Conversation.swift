import LearningCore
import SwiftUI

struct ConversationView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var audio = VoiceAudio()
    @State private var session: ConversationSession
    @State private var showSettings = false
    @State private var settings = ConversationOptions(language: "", scenario: "")
    @State private var liveSelection = false
    @State private var speakReplies = true
    @State private var draft = ""
    @State private var draftTake: VoiceAudio.Take?
    @State private var clips: [UUID: VoiceAudio.Take] = [:]
    @State private var clipOrder: [UUID] = []
    @State private var transcriptionTarget: TranscriptionTarget?
    @State private var sendAction: Task<Void, Never>?
    private let bottomID = "conversation-bottom"

    private enum TranscriptionTarget {
        case draft(UUID)
        case message(UUID)
    }

    init(language: Language, scenarioID: String? = nil,
         service: any ConversationService = UnconfiguredConversationService()) {
        let scenario = language.voiceScenarios.first { $0.id == scenarioID } ?? language.voiceScenarios.first
        let options = ConversationOptions(language: language.id, scenario: scenario?.id ?? "")
        _session = State(initialValue: ConversationSession(options: options, service: service))
    }

    private var language: Language? { Language(rawValue: session.options.language) }
    private var scenario: VoiceScenario? { language?.voiceScenarios.first { $0.id == session.options.scenario } }

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { reader in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 16) {
                        header
                        if let locale = language?.voiceLocale, scenario != nil {
                            if session.messages.isEmpty { liveIntroduction }
                            ForEach(session.messages) { message in
                                messageRow(message, locale: locale)
                            }
                            if !session.live {
                                if !session.scriptedChoices.isEmpty {
                                    Panel {
                                        SectionTitle("Suggested replies")
                                        ForEach(session.scriptedChoices) { choice in
                                            Button(choice.text) { session.chooseScriptedResponse(choice.id) }
                                                .buttonStyle(.bordered)
                                                .frame(minHeight: 44, alignment: .leading)
                                        }
                                    }
                                    .disabled(!audio.canSwitchExercise || draftTake != nil || !draft.isEmpty)
                                }
                                VoiceButton(title: "Next scripted prompt", icon: "arrow.right.circle") {
                                    session.nextPrompt()
                                }
                                .disabled(!audio.canSwitchExercise || draftTake != nil || !draft.isEmpty)
                            }
                            responseStatus
                        } else {
                            Text("Conversation practice is unavailable for this language.")
                                .foregroundStyle(.secondary)
                        }
                        Color.clear.frame(height: 1).id(bottomID).accessibilityHidden(true)
                    }
                    .frame(maxWidth: 560)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                    .frame(maxWidth: .infinity)
                }
                .fluentScrollViewport()
                .onChange(of: session.messages.last?.id) { _, id in
                    guard id != nil else { return }
                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.22)) {
                        reader.scrollTo(bottomID, anchor: .bottom)
                    }
                }
            }
            if let locale = language?.voiceLocale, scenario != nil { composer(locale: locale) }
        }
        .background(Color.canvas)
        .navigationTitle("Conversation")
        .fluentInlineTitle()
        .sheet(isPresented: $showSettings) { settingsSheet }
        .onChange(of: audio.lastTake?.id) { _, _ in
            guard let take = audio.lastTake else { return }
            draftTake = take
        }
        .onChange(of: audio.transcriptionRevision) { _, _ in applyTranscript(audio.transcript) }
        .onChange(of: session.messages.last?.id) { _, _ in
            guard speakReplies, session.live, let last = session.messages.last, last.role == .tutor,
                  let text = last.text, let locale = language?.voiceLocale, audio.canSwitchExercise else { return }
            audio.speak(text, locale: locale, purpose: .tutor, messageID: last.id)
        }
        .onChange(of: scenePhase) { _, phase in if phase == .background { cancelReply() } }
        .onDisappear {
            cancelReply()
            clips.removeAll()
            clipOrder.removeAll()
            draftTake = nil
            transcriptionTarget = nil
        }
        .voiceLifecycle(audio)
    }

    private var header: some View {
        HeroSurface(symbol: "bubble.left.and.bubble.right.fill") {
            Label(session.live ? "Live session" : "Offline practice",
                  systemImage: session.live ? "dot.radiowaves.left.and.right" : "bolt.slash.fill")
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 10).padding(.vertical, 6)
                .background(.white.opacity(0.16), in: Capsule())
            Text(session.live ? "Live tutor" : "Scripted practice")
                .font(.title2.weight(.heavy)).fontDesign(.rounded).accessibilityAddTraits(.isHeader)
            Text([language?.name, session.options.difficulty.title, scenario?.title].compactMap { $0 }.joined(separator: " · "))
                .font(.subheadline.weight(.medium))
            Button {
                settings = session.options
                liveSelection = session.live
                showSettings = true
            } label: {
                Label("Conversation settings", systemImage: "slider.horizontal.3")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 11).frame(minHeight: 44)
                    .background(.white.opacity(0.16), in: Capsule())
            }
            .buttonStyle(PressFeedback())
            .disabled(!audio.canSwitchExercise || session.isSending)
            if session.live {
                Text("Review your text before sending. Your text and recent chat go to FluentUp’s service. Recording and playback stay on this device.")
                    .font(.footnote).foregroundStyle(.white.opacity(0.89))
            }
        }
    }

    private var liveIntroduction: some View {
        Panel {
            Text("Start the conversation").font(.headline)
            if let cue = scenario?.cue { Text(cue).foregroundStyle(.secondary) }
        }
    }

    private func messageRow(_ message: ConversationMessage, locale: String) -> some View {
        let learner = message.role == .learner
        return VStack(alignment: learner ? .trailing : .leading, spacing: 5) {
            Label(messageLabel(message.role), systemImage: learner ? "person.fill" : "quote.bubble.fill")
                .font(.caption.weight(.bold))
                .foregroundStyle(learner ? Color.fluent : Color.fluentMint)
            VStack(alignment: .leading, spacing: 8) {
                if let text = message.text {
                    Text(verbatim: text).font(.body).textSelection(.enabled)
                }
                if learner {
                    if let take = clips[message.id] {
                        recordingControls(take, target: .message(message.id), locale: locale, inDraft: false)
                    } else if message.text == nil {
                        Text("Recording no longer available").font(.subheadline).foregroundStyle(.secondary)
                    }
                } else if let text = message.text {
                    let label = message.role == .scripted ? "Play prompt" : "Play tutor reply"
                    let stop = message.role == .scripted ? "Stop prompt" : "Stop tutor reply"
                    VoiceButton(title: audio.spokenMessageID == message.id ? stop : label, icon: "speaker.wave.2") {
                        audio.speak(text, locale: locale, purpose: message.role == .tutor ? .tutor : .reference,
                                    messageID: message.id)
                    }
                    .disabled(!audio.canSwitchExercise)
                    if message.id == session.messages.first?.id, message.role == .scripted, let cue = scenario?.cue {
                        Text(cue).font(.footnote).foregroundStyle(.secondary)
                    }
                }
                if !message.feedback.isEmpty {
                    DisclosureGroup("Tutor feedback") {
                        VStack(alignment: .leading, spacing: 12) {
                            ForEach(Array(message.feedback.enumerated()), id: \.offset) { _, item in
                                Panel(accent: .fluentGold) {
                                    Label(item.title, systemImage: "lightbulb").font(.caption.bold())
                                    Text(verbatim: item.text).font(.subheadline)
                                }
                            }
                        }
                        .padding(.vertical, 6)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .background {
                UnevenRoundedRectangle(topLeadingRadius: learner ? 22 : 6, bottomLeadingRadius: 22,
                                       bottomTrailingRadius: learner ? 6 : 22, topTrailingRadius: 22)
                    .fill(learner ? Color.fluent.opacity(0.13) : Color.surface)
                    .overlay {
                        UnevenRoundedRectangle(topLeadingRadius: learner ? 22 : 6, bottomLeadingRadius: 22,
                                               bottomTrailingRadius: learner ? 6 : 22, topTrailingRadius: 22)
                            .strokeBorder(.primary.opacity(0.06))
                    }
            }
        }
        .padding(.leading, learner ? 28 : 0)
        .padding(.trailing, learner ? 0 : 28)
        .frame(maxWidth: .infinity, alignment: learner ? .trailing : .leading)
    }

    private func messageLabel(_ role: ConversationMessage.Role) -> String {
        switch role {
        case .learner: "You"
        case .scripted: "Scripted prompt"
        case .tutor: "Tutor"
        }
    }

    @ViewBuilder private var responseStatus: some View {
        if session.isSending {
            HStack {
                ProgressView("Waiting for tutor")
                Spacer()
                Button("Cancel", action: cancelReply).frame(minHeight: 44)
            }
        } else if session.problem != nil || session.replyCancelled {
            Panel {
                Text(session.replyCancelled ? "Tutor reply cancelled." : (session.problem?.message ?? ""))
                    .font(.subheadline)
                if session.canRetry {
                    Button("Retry tutor reply") { sendAction = Task { await session.retry() } }.frame(minHeight: 44)
                }
                if session.hasPendingTurn {
                    Button("Discard pending response", role: .destructive) {
                        if let id = session.messages.last?.id { removeClip(id) }
                        session.discardPendingTurn()
                    }
                    .frame(minHeight: 44)
                }
            }
        }
    }

    private func composer(locale: String) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            VoiceStatus(audio: audio)
            if let take = draftTake {
                recordingControls(take, target: .draft(take.id), locale: locale, inDraft: true)
            }
            TextField("Type or transcribe a response", text: $draft, axis: .vertical)
                .accessibilityIdentifier("conversation-draft")
                .lineLimit(1...3)
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .fluentSurface(radius: 17)
                .disabled(!audio.canSwitchExercise || session.hasPendingTurn)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) { composerButtons }
                VStack(alignment: .leading, spacing: 6) { composerButtons }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity)
        .background(.regularMaterial)
    }

    @ViewBuilder private var composerButtons: some View {
        RecordButton(audio: audio, keepingPrevious: true)
            .disabled(draftTake != nil || session.hasPendingTurn)
        Button {
            submit()
        } label: {
            Label(session.live ? "Send to tutor" : "Add response", systemImage: "arrow.up")
                .fixedSize(horizontal: true, vertical: false)
                .frame(minHeight: 44)
        }
        .buttonStyle(.bordered)
        .disabled(!audio.canSwitchExercise || session.hasPendingTurn || !canSubmit)
    }

    private var canSubmit: Bool {
        let trimmed = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        return (trimmed.isEmpty ? !session.live && draftTake != nil :
                    trimmed.utf8.count <= ConversationRequest.maxTextBytes)
    }

    private func recordingControls(_ take: VoiceAudio.Take, target: TranscriptionTarget,
                                   locale: String, inDraft: Bool) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) { recordingButtons(take, target: target, locale: locale, inDraft: inDraft) }
            VStack(alignment: .leading, spacing: 0) {
                recordingButtons(take, target: target, locale: locale, inDraft: inDraft)
            }
        }
    }

    @ViewBuilder private func recordingButtons(_ take: VoiceAudio.Take, target: TranscriptionTarget,
                                               locale: String, inDraft: Bool) -> some View {
        let isPlaying = audio.replayURL == take.url
        VoiceButton(title: isPlaying ? "Stop replay" : "Replay", icon: "play.circle") { audio.replay(take) }
            .disabled(!audio.canSwitchExercise)
        if inDraft || !session.live {
            VoiceButton(title: "Transcribe", icon: "text.bubble") {
                transcriptionTarget = target
                Task { await audio.transcribe(take, locale: locale) }
            }
            .accessibilityHint("Speech recognition runs on this device")
            .disabled(audio.phase != .idle)
        }
        if inDraft || !session.live {
            Button(role: .destructive) {
                if inDraft {
                    audio.discard(take)
                    draftTake = nil
                    transcriptionTarget = nil
                } else if case .message(let id) = target {
                    removeClip(id)
                    session.removeScriptedResponse(id: id)
                }
            } label: {
                Image(systemName: "trash")
                    .frame(minWidth: 44, minHeight: 44)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(inDraft ? "Discard recording" : "Discard response")
            .disabled(!audio.canSwitchExercise)
        }
    }

    private func applyTranscript(_ text: String?) {
        guard let text, let target = transcriptionTarget else { return }
        transcriptionTarget = nil
        switch target {
        case .draft(let id):
            guard draftTake?.id == id else { return }
            draft = text
        case .message(let id):
            session.updateScriptedTranscript(text, for: id)
        }
    }

    private func submit() {
        guard canSubmit, audio.canSwitchExercise, !session.hasPendingTurn else { return }
        let text = draft
        let take = draftTake
        let id = UUID()
        if session.live {
            transferDraft(take, to: id)
            sendAction = Task { await session.send(text, id: id) }
        } else if session.addScriptedResponse(id: id, text: text, hasRecording: take != nil) {
            transferDraft(take, to: id)
        }
    }

    private func cancelReply() {
        session.cancel()
        sendAction?.cancel()
        sendAction = nil
    }

    private func transferDraft(_ take: VoiceAudio.Take?, to id: UUID) {
        if let take {
            clips[id] = take
            clipOrder.append(id)
            if clipOrder.count > 8, let oldest = clipOrder.first { removeClip(oldest) }
        }
        draft = ""
        draftTake = nil
        transcriptionTarget = nil
    }

    private func removeClip(_ id: UUID) {
        if let clip = clips.removeValue(forKey: id) { audio.discard(clip) }
        clipOrder.removeAll { $0 == id }
    }

    private var settingsSheet: some View {
        NavigationStack {
            Form {
                Section {
                    PageHeading(title: "Set the scene", detail: "Choose your language, scenario and difficulty.")
                }
                .listRowBackground(Color.canvas)
                Section("Practice setup") {
                    Picker("Language", selection: $settings.language) {
                        ForEach(Language.available.filter { !$0.voiceScenarios.isEmpty }) { Text($0.name).tag($0.id) }
                    }
                    .accessibilityIdentifier("conversation-language")
                    Picker("Scenario", selection: $settings.scenario) {
                        ForEach(Language(rawValue: settings.language)?.voiceScenarios ?? []) { Text($0.title).tag($0.id) }
                    }
                    .accessibilityIdentifier("conversation-scenario")
                    Picker("Difficulty", selection: $settings.difficulty) {
                        ForEach(ConversationDifficulty.allCases) { Text($0.title).tag($0) }
                    }
                    .accessibilityIdentifier("conversation-difficulty")
                    if session.isLiveAvailable {
                        Toggle("Use live tutor", isOn: $liveSelection)
                    }
                }
                Section("Tutor preferences") {
                    Toggle("Grammar and vocabulary feedback", isOn: $settings.feedback)
                        .disabled(!liveSelection)
                    Toggle("Speak tutor replies automatically", isOn: $speakReplies)
                        .disabled(!liveSelection)
                    if !liveSelection {
                        Text("Live conversation and tutor feedback require a connected backend.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                }
                Section {
                    Button("Start new conversation") {
                        guard session.start(options: settings, live: liveSelection) else { return }
                        audio.clear()
                        clips.removeAll()
                        clipOrder.removeAll()
                        draft = ""
                        draftTake = nil
                        transcriptionTarget = nil
                        showSettings = false
                    }
                } footer: {
                    Text("Starting a new conversation clears the current chat and its local recordings.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.canvas)
            .navigationTitle("Conversation settings")
            .fluentInlineTitle()
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { showSettings = false } } }
            .onChange(of: settings.language) { _, id in
                settings.scenario = Language(rawValue: id)?.voiceScenarios.first?.id ?? ""
            }
        }
    }
}
