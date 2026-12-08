import SwiftData
import SwiftUI
import LearningCore

struct SpeakingExerciseView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var audio = VoiceAudio()
    @State private var takeCount = 0
    @State private var sessionID = UUID()
    @State private var completed = false
    @State private var saveFailed = false
    @State private var compareModel = false
    @State private var referenceID = UUID()
    @State private var comparisonSpeed = SpeechSpeed.normal
    @State private var nextComparison = ComparisonSource.reference
    let prompt: SpeakingPrompt

    private enum ComparisonSource { case reference, recording }

    private var wordComparison: PhraseComparison? {
        guard prompt.kind != .challenge || compareModel,
              !audio.hasUncertainTranscript, let transcript = audio.transcript else { return nil }
        return SpeakingText.comparison(expected: prompt.text, heard: transcript, language: prompt.language)
    }

    var body: some View {
        ScrollViewReader { reader in
            Page {
                PageHeading(title: prompt.topic, detail: "\(prompt.language.name) · \(prompt.level.label) · \(prompt.length)")
                    .id("speaking-top")
                if completed {
                    completionPanel
                } else if let locale = prompt.language.voiceLocale {
                    referencePanel(locale: locale)
                    recordingPanel(locale: locale)
                }
            }
            .onChange(of: completed) { _, _ in reader.scrollTo("speaking-top", anchor: .top) }
        }
        .navigationTitle(prompt.kind.title)
        .fluentInlineTitle()
        .onChange(of: audio.lastTake?.id) { _, id in
            if id != nil {
                takeCount += 1
                nextComparison = .reference
            }
        }
        .voiceLifecycle(audio)
        .alert("Couldn’t save this practice", isPresented: $saveFailed) {
            Button("OK", role: .cancel) {}
        }
    }

    private func referencePanel(locale: String) -> some View {
        Panel(accent: .fluentMint) {
            if let objective = prompt.challenge {
                Label(objective, systemImage: "target").font(.subheadline.weight(.semibold))
            }
            if let guidance = prompt.guidance {
                Text(guidance).font(.subheadline).foregroundStyle(.secondary)
            }
            if !prompt.examples.isEmpty {
                Text(prompt.examples.joined(separator: " · ")).font(.subheadline)
                Menu("Listen to an example word") {
                    ForEach(prompt.examples, id: \.self) { word in
                        Button(word) {
                            audio.speak(word, locale: locale, speed: .normal)
                        }
                    }
                }
                .frame(minHeight: 44, alignment: .leading)
                .disabled(!audio.canSwitchExercise)
            }
            SectionTitle(prompt.kind == .challenge ? "Model response" : "Listen to the reference")
            Text(prompt.text)
                .font(.title2.weight(.semibold))
                .textSelection(.enabled)
                .accessibilityIdentifier("speaking-target")
            referenceControl(locale: locale, speed: .normal, title: "Play reference", stop: "Stop reference",
                             icon: "speaker.wave.2")
            referenceControl(locale: locale, speed: .slow, title: "Play slowly", stop: "Stop slow reference",
                             icon: "tortoise")
        }
    }

    private func recordingPanel(locale: String) -> some View {
        Panel(accent: .fluentCoral) {
            SectionTitle("Record and compare")
            Text("Replay your take beside the reference. Recordings are removed when you leave this exercise or save the session.")
                .font(.subheadline).foregroundStyle(.secondary)
            RecordButton(audio: audio)
            VoiceStatus(audio: audio)
            if audio.phase == .recording {
                TimelineView(.periodic(from: .now, by: 0.08)) { _ in
                    if let level = audio.recordingLevel() {
                        ProgressView(value: Double(level))
                            .tint(.fluentCoral)
                            .accessibilityHidden(true)
                    }
                }
            }
            if let take = audio.lastTake {
                VoiceButton(title: audio.phase == .replay ? "Stop replay" : "Replay my recording", icon: "play.circle") {
                    audio.replay(take)
                }
                .disabled(!audio.canSwitchExercise)
                Button(nextComparison == .reference ? "A/B · Play reference" : "A/B · Play my take") {
                    switch nextComparison {
                    case .reference: playReference(locale: locale, speed: comparisonSpeed)
                    case .recording: audio.replay(take)
                    }
                    nextComparison = nextComparison == .reference ? .recording : .reference
                }
                .buttonStyle(.bordered)
                .frame(minHeight: 44)
                .disabled(audio.phase != .idle)
                VoiceButton(title: "Transcribe on device", icon: "text.bubble") {
                    Task { await audio.transcribe(take, locale: locale) }
                }
                .disabled(audio.phase != .idle)
                Button("Retry exercise") { audio.clear() }
                    .frame(minHeight: 44)
                    .disabled(!audio.canSwitchExercise)
                if prompt.kind == .challenge {
                    Toggle("Compare transcript with model words", isOn: $compareModel)
                    Text("Use playback to compare a personal response. Different wording can be appropriate.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                if let transcript = audio.transcript {
                    Text("Recognized speech").font(.headline)
                    Text(transcript).textSelection(.enabled)
                    if audio.hasUncertainTranscript {
                        Text("Recognition is uncertain. Listen to your recording and the reference to compare by ear.")
                            .font(.subheadline).foregroundStyle(.secondary)
                    } else if let selection = wordComparison {
                        SpeakingWordFeedback(comparison: selection)
                    }
                }
                PrimaryButton(title: "Save practice session") { save() }
                    .disabled(!audio.canSwitchExercise)
            }
            Text("Transcription is optional and may be unavailable. Word matching cannot measure pronunciation or accent.")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }

    private var completionPanel: some View {
        Group {
            HeroSurface(symbol: "checkmark.seal") {
                HStack {
                    Text("Practice saved").font(.title.weight(.bold)).accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 0)
                    FluentCompanion(celebrate: true).frame(width: 58)
                }
                Text(prompt.topic)
                Text(takeCount == 1 ? "One take practiced" : "\(takeCount) takes practiced")
                    .font(.subheadline)
            }
            PrimaryButton(title: "Practice again") {
                sessionID = UUID()
                takeCount = 0
                nextComparison = .reference
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { completed = false }
            }
        }
    }

    private func referenceControl(locale: String, speed: SpeechSpeed, title: String, stop: String,
                                  icon: String) -> some View {
        let playing = audio.spokenMessageID == referenceID && audio.speechSpeed == speed
        return Button {
            playReference(locale: locale, speed: speed)
        } label: {
            Label(playing ? stop : title, systemImage: icon)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.bordered)
        .disabled(!audio.canSwitchExercise)
    }

    private func playReference(locale: String, speed: SpeechSpeed) {
        comparisonSpeed = speed
        audio.speak(prompt.text, locale: locale, messageID: referenceID, speed: speed)
    }

    private func save() {
        guard audio.lastTake != nil,
              let outcome = SpeakingOutcome(takeCount: takeCount,
                                            reviewedWordDifferences: wordComparison?.isMatch == false) else { return }
        do {
            try SpeakingSession.save(id: sessionID, prompt: prompt, outcome: outcome, in: context)
            audio.clear()
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { completed = true }
        } catch { saveFailed = true }
    }
}

private struct SpeakingWordFeedback: View {
    let comparison: PhraseComparison

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(comparison.isMatch ? "Recognized words match" : "Words to listen for",
                  systemImage: comparison.isMatch ? "checkmark.seal" : "headphones")
                .font(.subheadline.bold())
            ForEach(Array(comparison.words.enumerated()), id: \.offset) { _, word in
                switch word {
                case .same(let value):
                    Label(value, systemImage: "checkmark")
                        .foregroundStyle(Color.fluentMint)
                        .accessibilityLabel("Matched word: \(value)")
                case .missing(let value):
                    Label("Possibly missing: \(value)", systemImage: "minus.circle")
                case .extra(let value):
                    Label("Extra word heard: \(value)", systemImage: "plus.circle")
                case let .substituted(expected, heard):
                    Label("Expected “\(expected)”, heard “\(heard)”", systemImage: "arrow.left.arrow.right")
                }
            }
            if !comparison.isMatch {
                Text("Listen to the marked words at slow speed, then try the full phrase again.")
                    .foregroundStyle(.secondary)
            }
        }
        .font(.subheadline)
    }
}
