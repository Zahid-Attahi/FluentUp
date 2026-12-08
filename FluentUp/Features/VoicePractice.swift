import AVFoundation
import LearningCore
import SwiftUI
import SwiftData

struct SpeakView: View {
    let profile: GuestProfile

    var body: some View {
        Page {
            PageHeading(title: "Speak", detail: "Practice in \(profile.language.name)")
            HeroSurface(symbol: "waveform", accent: Color(red: 0.61, green: 0.90, blue: 0.80)) {
                Label("Offline practice", systemImage: "bolt.slash.fill")
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(.white.opacity(0.17), in: Capsule())
                Text("Find your voice").font(.largeTitle.weight(.heavy)).fontDesign(.rounded)
                    .accessibilityAddTraits(.isHeader)
                Text("Take turns with scripted prompts. Reply by voice or text.")
                    .font(.subheadline)
                NavigationLink {
                    ConversationView(language: profile.language)
                } label: {
                    Label("Start a conversation", systemImage: "arrow.right")
                        .font(.subheadline.bold()).padding(.horizontal, 14).frame(minHeight: 46)
                        .foregroundStyle(Color.heroInk).background(.white, in: Capsule())
                }
                .buttonStyle(PressFeedback())
            }
            NavigationLink {
                ConversationStudioView(language: profile.language)
            } label: {
                FeatureTile(title: "Conversation Studio", detail: "Talk with an offline partner and resume where you left off.",
                            symbol: "person.2.wave.2", tint: .fluent)
            }
            .accessibilityIdentifier("open-conversation-studio")
            NavigationLink {
                ShadowingStudio(language: profile.language)
            } label: {
                FeatureTile(title: "Shadowing Studio", detail: "Listen, record and compare your take.",
                            symbol: "waveform.and.mic", tint: .fluentMint)
            }
            .accessibilityIdentifier("speak-shadowing")
            NavigationLink {
                ShadowingStudio(language: .english, kind: .challenge)
            } label: {
                FeatureTile(title: "Speaking challenges", detail: "Prepare and record an English response to a real situation.",
                            symbol: "text.bubble", tint: .fluent)
            }
            .accessibilityIdentifier("speak-challenges")
            SectionTitle("Choose a scenario")
            ForEach(profile.language.voiceScenarios.filter { ["cafe", "travel", "social"].contains($0.id) }) { scenario in
                NavigationLink {
                    ConversationView(language: profile.language, scenarioID: scenario.id)
                } label: {
                    FeatureTile(title: scenario.title, detail: scenario.cue,
                                symbol: scenario.id == "cafe" ? "cup.and.saucer" :
                                    scenario.id == "travel" ? "train.side.front.car" : "calendar",
                                tint: .fluent)
                }
            }
            SectionTitle("Voice studio")
            NavigationLink {
                PronunciationView(language: profile.language)
            } label: {
                FeatureTile(title: "Pronunciation Coach", detail: "Record and compare the words your device recognizes.",
                            symbol: "waveform", tint: .fluentCoral)
            }
            .accessibilityIdentifier("speak-coach")
            NavigationLink {
                ListeningView(language: profile.language)
            } label: {
                FeatureTile(title: "Listening Practice", detail: "Match a spoken phrase to its text.",
                            symbol: "headphones", tint: .fluentMint)
            }
        }
        .buttonStyle(PressFeedback())
        .navigationTitle("Speak")
        .fluentRootNavigation()
    }
}

struct VoiceBanner: View {
    let title: String
    let detail: String
    let symbol: String

    var body: some View {
        HeroSurface(symbol: symbol, accent: Color(red: 0.61, green: 0.89, blue: 0.80)) {
            Image(systemName: symbol).font(.title2.weight(.semibold)).accessibilityHidden(true)
            Text(title).font(.title.weight(.heavy)).fontDesign(.rounded).accessibilityAddTraits(.isHeader)
            Text(detail).font(.subheadline).foregroundStyle(.white.opacity(0.92))
        }
    }
}

struct VoiceStatus: View {
    let audio: VoiceAudio
    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var privacySettingsURL: URL? {
        #if os(macOS)
        URL(string: "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension")
        #else
        URL(string: UIApplication.openSettingsURLString)
        #endif
    }

    var body: some View {
        switch audio.phase {
        case .recording:
            Label {
                Text("Recording · 30-second limit")
            } icon: {
                if reduceMotion {
                    Image(systemName: "record.circle")
                } else {
                    Image(systemName: "record.circle").symbolEffect(.pulse)
                }
            }
            .font(.headline)
            .accessibilityAddTraits(.updatesFrequently)
        case .requesting:
            ProgressView("Waiting for permission")
        case .preparing:
            ProgressView("Preparing microphone")
        case .transcribing:
            ProgressView("Transcribing on this device")
        case .reference:
            Label(audio.speechPurpose == .tutor ? "Playing tutor reply" : "Playing reference", systemImage: "speaker.wave.2")
        case .replay:
            Label("Playing your recording", systemImage: "play.circle")
        case .idle:
            if let notice = audio.notice {
                VStack(alignment: .leading, spacing: 6) {
                    Label(notice.message, systemImage: "exclamationmark.circle").font(.subheadline)
                    if notice.settings, let settings = privacySettingsURL {
                        Button("Open Settings") { openURL(settings) }.frame(minHeight: 44)
                    }
                }
            }
        }
    }
}

struct RecordButton: View {
    let audio: VoiceAudio
    var keepingPrevious = false

    var body: some View {
        Button {
            switch audio.phase {
            case .recording: audio.finishRecording()
            case .preparing: audio.cancelPreparation()
            default: Task { await audio.record(keepingPrevious: keepingPrevious) }
            }
        } label: {
            Label(title, systemImage: audio.phase == .recording || audio.phase == .preparing ? "stop.fill" : "mic.fill")
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 48)
                .padding(.horizontal, 9)
                .foregroundStyle(.white)
                .background(audio.phase == .recording ? Color(red: 0.66, green: 0.24, blue: 0.28) : Color.actionOrchid,
                            in: Capsule())
        }
        .buttonStyle(PressFeedback())
        .disabled(audio.phase == .requesting || audio.phase == .transcribing)
    }

    private var title: String {
        switch audio.phase {
        case .recording: "Stop recording"
        case .preparing: "Cancel recording setup"
        default: audio.lastTake != nil && !keepingPrevious ? "Record another take" : "Record voice"
        }
    }

}

struct VoiceButton: View {
    let title: String
    let icon: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: icon).frame(minHeight: 44)
        }
        .buttonStyle(.borderless)
        .font(.subheadline.weight(.semibold))
    }
}

private struct VoiceLifecycle: ViewModifier {
    @Environment(\.scenePhase) private var scenePhase
    let audio: VoiceAudio

    @ViewBuilder func body(content: Content) -> some View {
        let lifecycle = content
            .onAppear { audio.appear() }
            .onDisappear { audio.disappear() }
            .onChange(of: scenePhase) { _, phase in
                if phase == .background || (phase == .inactive && (audio.phase == .recording || audio.phase == .preparing)) {
                    audio.interrupt()
                }
            }
        #if os(iOS)
        lifecycle
            .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification)) { notification in
                if let raw = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                   AVAudioSession.InterruptionType(rawValue: raw) == .began {
                    audio.interrupt()
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.mediaServicesWereResetNotification)) { _ in
                audio.interrupt()
            }
            .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.routeChangeNotification)) { notification in
                if let raw = notification.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt,
                   AVAudioSession.RouteChangeReason(rawValue: raw) == .oldDeviceUnavailable {
                    audio.interrupt()
                }
            }
        #else
        lifecycle
        #endif
    }
}

extension View {
    func voiceLifecycle(_ audio: VoiceAudio) -> some View { modifier(VoiceLifecycle(audio: audio)) }
}

struct PronunciationView: View {
    @Environment(\.modelContext) private var context
    @Query private var reviews: [StudyReview]
    @State private var saveFailed = false
    @State private var audio = VoiceAudio()
    @State private var selection: Language
    @State private var promptIndex: Int

    init(language: Language, promptID: String? = nil) {
        let language = language.voiceLocale == nil ? .english : language
        _selection = State(initialValue: language)
        _promptIndex = State(initialValue: language.pronunciationPrompts.firstIndex { $0.id == promptID } ?? 0)
    }

    var body: some View {
        Page {
            VoiceBanner(title: selection == .english ? "American English" : "Mexican Spanish",
                        detail: "Compare your recording with a reference voice.", symbol: "mouth")
            Panel {
                Text("\(selection.pronunciationPrompts.filter(isCompleted).count) of \(selection.pronunciationPrompts.count) phrases completed")
                    .font(.subheadline.weight(.semibold))
                Picker("Practice language", selection: $selection) {
                    ForEach(Language.available.filter { $0.voiceLocale != nil }) { Text($0.name).tag($0) }
                }
                .disabled(!audio.canSwitchExercise)
                Picker("Sound or skill", selection: $promptIndex) {
                    ForEach(Array(selection.pronunciationPrompts.enumerated()), id: \.element.id) { index, prompt in
                        Text(prompt.topic).tag(index)
                    }
                }
                .disabled(!audio.canSwitchExercise)
            }
            if selection.pronunciationPrompts.indices.contains(promptIndex),
               let locale = selection.voiceLocale {
                promptPanel(selection.pronunciationPrompts[promptIndex], locale: locale)
            }
            if selection == .english {
                NavigationLink {
                    ShadowingStudio(language: .english, kind: .pronunciation)
                } label: {
                    FeatureTile(title: "American English sounds", detail: "Guided drills for clearer speech.",
                                symbol: "mouth", tint: .fluent)
                }
                .buttonStyle(PressFeedback())
                .disabled(!audio.canSwitchExercise)
            }
        }
        .navigationTitle("Pronunciation Coach")
        .fluentInlineTitle()
        .onChange(of: selection) { _, _ in promptIndex = 0; audio.clear() }
        .onChange(of: promptIndex) { _, _ in audio.clear() }
        .voiceLifecycle(audio)
        .alert("Couldn’t save your practice", isPresented: $saveFailed) { Button("OK", role: .cancel) {} }
    }

    private func promptPanel(_ prompt: VoicePrompt, locale: String) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Panel(accent: .fluentCoral) {
                SymbolBadge(symbol: "waveform", tint: .fluentCoral)
                Text(prompt.topic).font(.subheadline.weight(.semibold)).foregroundStyle(Color.fluent)
                Text(prompt.text).font(.title2.bold())
                if isCompleted(prompt) {
                    Label("Completed", systemImage: "checkmark.seal.fill").foregroundStyle(Color.fluent)
                }
                let playing = audio.phase == .reference
                VoiceButton(title: playing && audio.speechSpeed == .normal ? "Stop reference" : "Play reference",
                            icon: "speaker.wave.2") {
                    audio.speak(prompt.text, locale: locale, speed: .normal)
                }
                .disabled(!audio.canSwitchExercise)
                VoiceButton(title: playing && audio.speechSpeed == .slow ? "Stop slow reference" : "Play slowly",
                            icon: "tortoise") {
                    audio.speak(prompt.text, locale: locale, speed: .slow)
                }
                .disabled(!audio.canSwitchExercise)
                Divider()
                Label("Pronunciation tip", systemImage: "lightbulb")
                    .font(.subheadline.weight(.semibold))
                Text(prompt.tip).font(.subheadline).foregroundStyle(.secondary)
            }
            Panel {
                Text("Your take").font(.headline).accessibilityAddTraits(.isHeader)
                Text("Record when you’re ready. Audio stays on this device for this session.")
                    .font(.subheadline).foregroundStyle(.secondary)
                RecordButton(audio: audio)
                VoiceStatus(audio: audio)
                if let take = audio.lastTake {
                    VoiceButton(title: audio.phase == .replay ? "Stop replay" : "Replay my recording", icon: "play.circle") {
                        audio.replay(take)
                    }
                    .disabled(!audio.canSwitchExercise)
                    VoiceButton(title: "Transcribe on device", icon: "text.bubble") {
                        Task { await audio.transcribe(take, locale: locale) }
                    }
                    .disabled(audio.phase != .idle)
                    VoiceButton(title: "Discard take", icon: "trash") { audio.clear() }
                        .disabled(!audio.canSwitchExercise)
                }
                if let transcript = audio.transcript {
                    Text("Recognized speech").font(.subheadline.bold())
                    Text(transcript)
                    phraseResult(PhraseComparison(expected: prompt.text, heard: transcript), prompt: prompt)
                }
                Text("Phrase match compares the words recognized by your device. It does not measure pronunciation accuracy.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
    }

    private func isCompleted(_ prompt: VoicePrompt) -> Bool {
        reviews.contains { $0.key == completionKey(prompt) }
    }

    private func completionKey(_ prompt: VoicePrompt) -> String {
        "pronunciation/\(selection.id)/\(prompt.id)"
    }

    private func phraseResult(_ comparison: PhraseComparison, prompt: VoicePrompt) -> some View {
        Panel(accent: comparison.isMatch ? .fluentMint : .fluentGold) {
            Label(comparison.isMatch ? "Phrase match" : "Words to try again",
                  systemImage: comparison.isMatch ? "checkmark.seal.fill" : "waveform.badge.magnifyingglass")
                .font(.headline)
                .foregroundStyle(comparison.isMatch ? Color.fluentMint : Color.fluentGold)
            ForEach(Array(comparison.words.enumerated()), id: \.offset) { _, word in
                switch word {
                case .same(let value):
                    Label(value, systemImage: "checkmark").accessibilityLabel("Recognized: \(value)")
                case .missing(let expected):
                    Label("Missing: \(expected)", systemImage: "minus.circle")
                case .extra(let heard):
                    Label("Extra: \(heard)", systemImage: "plus.circle")
                case .substituted(let expected, let heard):
                    Label("Expected “\(expected)”, heard “\(heard)”", systemImage: "arrow.left.arrow.right")
                }
            }
            if comparison.isMatch && !isCompleted(prompt) {
                PrimaryButton(title: "Mark phrase complete") {
                    guard !isCompleted(prompt) else { return }
                    do {
                        try recordReview(key: completionKey(prompt), remembered: true, in: context)
                        _ = saveChanges(context) { saveFailed = true }
                    } catch {
                        context.rollback()
                        saveFailed = true
                    }
                }
            }
        }
        .font(.subheadline)
    }

}

struct ListeningView: View {
    @State private var audio = VoiceAudio()
    @State private var index = 0
    @State private var selection: String?
    @State private var revealed = false
    let language: Language

    var body: some View {
        Page {
            VoiceBanner(title: "Train your ear", detail: language.name, symbol: "headphones")
            if let locale = language.voiceLocale, !language.pronunciationPrompts.isEmpty {
                exercise(locale: locale, prompts: language.pronunciationPrompts)
            } else {
                Text("Listening exercises are unavailable for \(language.name).")
            }
        }
        .navigationTitle("Listening Practice")
        .fluentInlineTitle()
        .voiceLifecycle(audio)
    }

    private func exercise(locale: String, prompts: [VoicePrompt]) -> some View {
        let prompt = prompts[index]
        return Panel {
            Text("Which phrase do you hear?").font(.title2.bold()).accessibilityAddTraits(.isHeader)
            VoiceButton(title: audio.phase == .reference ? "Stop audio" : "Play phrase", icon: "speaker.wave.2") {
                audio.speak(prompt.text, locale: locale)
            }
            VoiceStatus(audio: audio)
            ForEach(prompts.map(\.text).sorted(), id: \.self) { text in
                Button {
                    selection = text
                } label: {
                    Label(text, systemImage: text == selection ? "largecircle.fill.circle" : "circle")
                        .frame(minHeight: 44)
                }
                .buttonStyle(.borderless)
                .accessibilityAddTraits(selection == text ? .isSelected : [])
                .disabled(revealed)
            }
            if revealed {
                Text(selection == prompt.text ? "Correct" : "You heard: \(prompt.text)").font(.headline)
                PrimaryButton(title: "Next phrase") {
                    audio.clear()
                    index = (index + 1) % prompts.count
                    selection = nil
                    revealed = false
                }
            } else {
                PrimaryButton(title: "Check answer") { revealed = true }.disabled(selection == nil)
            }
        }
    }

}
