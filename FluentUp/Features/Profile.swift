import AVFoundation
import SwiftUI
import SwiftData
import LearningCore

struct ProfileView: View {
    @Environment(\.modelContext) private var context
    @Query private var plans: [LanguagePlan]
    private var history = LearningHistory()
    @Environment(\.calendar) private var calendar
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var saveFailed = false
    @State private var showPrivacy = false
    let profile: GuestProfile

    init(profile: GuestProfile) { self.profile = profile }

    private var plan: LanguagePlan? { plans.first { $0.languageID == profile.languageID } }

    var body: some View {
        let language = profile.language
        let lessons = Dictionary(uniqueKeysWithValues: language.lessons.map { ($0.id, $0) })
        let courseAttempts = history.attempts.filter { $0.languageID == profile.languageID }
        let completed = Set(courseAttempts.map(\.lessonID)).intersection(lessons.keys)
        let completedMissions = history.missions.filter { $0.languageID == language.id && $0.completedAt != nil }
        let xp = bestLessonXP(for: language, attempts: courseAttempts).values.reduce(0, +)
            + completedMissions.map(\.reward).reduce(0, +)
        let now = Date.now
        let activity = history.events(for: language, now: now).map { StudyActivity(date: $0.date, seconds: 0) }
        let streak = StudyActivity.streak(activity, today: now, calendar: calendar)
        let latestMisses = courseAttempts.sorted { $0.finishedAt > $1.finishedAt }
            .reduce(into: [String: Set<String>]()) { result, attempt in
                if result[attempt.lessonID] == nil { result[attempt.lessonID] = Set(attempt.missedIDs) }
            }
        Page {
            PageHeading(title: "Profile", detail: "Your learning progress and preferences")
            HeroSurface(symbol: "person.crop.circle.fill") {
                Image(systemName: "person.crop.circle.fill").font(.title).accessibilityHidden(true)
                Text("Guest learner").font(.largeTitle.weight(.heavy)).fontDesign(.rounded)
                    .accessibilityAddTraits(.isHeader)
                NavigationLink { LibraryView(profile: profile) } label: {
                    Label("Learning \(language.name)", systemImage: "globe")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 12).frame(minHeight: 44)
                        .background(.white.opacity(0.18), in: Capsule())
                }
                .buttonStyle(PressFeedback())
                Text("Your progress stays on this device.").font(.footnote)
            }
            let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 8)) :
                AnyLayout(HStackLayout(alignment: .top, spacing: 8))
            layout {
                MetricTile(value: xp, label: "XP earned", symbol: "sparkle")
                MetricTile(value: streak, label: "Day streak", symbol: "flame.fill", tint: .fluentCoral)
                MetricTile(value: completed.count, label: "Lessons done", symbol: "checkmark.seal", tint: .fluentMint)
            }
            WeekActivity(dates: courseAttempts.map(\.finishedAt), today: .now, calendar: calendar)
            if !completedMissions.isEmpty {
                Panel(accent: .fluentMint) {
                    LabeledContent("Missions completed", value: completedMissions.count.formatted())
                }
            }
            NavigationLink {
                Page(loadsLazily: true) {
                    PageHeading(title: "Lesson history", detail: language.name)
                    if courseAttempts.isEmpty {
                        ContentUnavailableView("No completions yet", systemImage: "clock",
                                               description: Text("Finished lessons will appear here."))
                    }
                    ForEach(courseAttempts.sorted { $0.finishedAt > $1.finishedAt }) { attempt in
                        Panel {
                            Text(lessons[attempt.lessonID]?.title ?? attempt.lessonID).font(.headline)
                            Text(attempt.finishedAt, format: .dateTime.year().month().day())
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                }
                .navigationTitle("Lesson history")
                .fluentInlineTitle()
            } label: {
                Label("Lesson history", systemImage: "clock.arrow.circlepath")
                    .frame(minHeight: 44)
            }
            preferences(language: language)
            VoiceSettingsPanel()
            NavigationLink { LearningInsightsView(language: language) } label: {
                FeatureTile(title: "Learning Insights", detail: "See your activity and weekly review", symbol: "chart.bar")
            }
            .buttonStyle(PressFeedback())
            .accessibilityIdentifier("profile-insights")
            NavigationLink { LearningAchievementsView(language: language) } label: {
                FeatureTile(title: "Achievements", detail: "See what you’ve earned", symbol: "medal", tint: .fluentGold)
            }
            .buttonStyle(PressFeedback())
            Panel {
                SectionTitle("Privacy")
                Button { showPrivacy = true } label: {
                    Label("On-device data and microphone access", systemImage: "hand.raised")
                        .frame(minHeight: 44, alignment: .leading)
                }
            }
            Panel {
                SectionTitle("Progress by unit")
                ForEach(language.units) { unit in
                    let count = unit.lessons.filter { completed.contains($0.id) }.count
                    HStack(alignment: .top, spacing: 10) {
                        SymbolBadge(symbol: unit.symbol, tint: count == unit.lessons.count ? .fluentMint : .fluent, size: 35)
                        VStack(alignment: .leading, spacing: 5) {
                            Text(unit.title).font(.subheadline.weight(.semibold))
                            Text("\(count) of \(unit.lessons.count) complete")
                                .font(.caption).foregroundStyle(.secondary)
                            ProgressTrack(fraction: Double(count) / Double(max(1, unit.lessons.count)))
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            Panel(accent: .fluentMint) {
                LabeledContent("Vocabulary recognized", value: StudyMetrics.vocabulary(
                    in: profile.language, latestMisses: latestMisses).formatted())
                LabeledContent("Pronunciation phrases", value: history.reviews.filter {
                    $0.key.hasPrefix("pronunciation/\(profile.languageID)/")
                }.count.formatted())
            }
        }
        .navigationTitle("Profile")
        .fluentRootNavigation()
        .sheet(isPresented: $showPrivacy) {
            Page {
                PageHeading(title: "Privacy", detail: "How FluentUp handles your practice data")
                Panel {
                    Label("Local progress", systemImage: "lock")
                        .font(.headline)
                    Text("Lesson history, XP, and preferences stay on this device.")
                    Label("Microphone", systemImage: "mic")
                        .font(.headline)
                    Text("Recording starts from a recording control. Your temporary recordings stay on this device, and supported transcription runs on-device.")
                    Label("Offline conversation", systemImage: "bubble.left.and.bubble.right")
                        .font(.headline)
                    Text("Scripted practice works offline. Live AI is unavailable in this build.")
                }
                PrimaryButton(title: "Done") { showPrivacy = false }
            }
            #if os(macOS)
            .frame(minWidth: 440, minHeight: 420)
            #endif
        }
        .alert("Couldn’t save settings", isPresented: $saveFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Try changing the setting again.")
        }
    }

    private func preferences(language: Language) -> some View {
        Panel {
            SectionTitle("Learning preferences")
            if let plan {
                Picker("Current proficiency", selection: setting(plan, \.levelID)) {
                    ForEach(Level.allCases) { Text($0.label).tag($0.id) }
                }
                .frame(minHeight: 44)
            }
            MinutesPicker(minutes: setting(profile, \.dailyMinutes)).frame(minHeight: 44)
            Picker("Theme", selection: setting(profile, \.appearance)) {
                ForEach(["System", "Light", "Dark"], id: \.self) { Text($0) }
            }
            .accessibilityIdentifier("profile-theme")
            .frame(minHeight: 44)
            if let plan {
                Divider()
                Text("Goals for \(language.name)").font(.headline)
                ForEach(Goal.allCases.filter { $0 != .pronunciation || language == .english }) { goal in
                    Toggle(goal.rawValue, isOn: Binding(get: { plan.goalIDs.contains(goal.id) }, set: { selected in
                        if selected {
                            plan.goalIDs = Array(Set(plan.goalIDs + [goal.id])).sorted()
                        } else {
                            plan.goalIDs.removeAll { $0 == goal.id }
                        }
                        persist()
                    }))
                    .frame(minHeight: 44)
                }
            }
        }
    }

    private func persist() { _ = saveChanges(context) { saveFailed = true } }

    private func setting<Model: AnyObject, Value>(_ model: Model, _ keyPath: ReferenceWritableKeyPath<Model, Value>) -> Binding<Value> {
        Binding(get: { model[keyPath: keyPath] }, set: { value in
            model[keyPath: keyPath] = value
            persist()
        })
    }
}

struct VoiceSettingsPanel: View {
    @AppStorage(SpeechVoices.speedKey) private var speed = SpeechSpeed.normal
    @State private var voices: [AVSpeechSynthesisVoice] = []
    @State private var audio = VoiceAudio()

    var body: some View {
        Panel {
            SectionTitle("Voice Settings")
            Picker("Playback speed", selection: $speed) {
                ForEach(SpeechSpeed.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("voice-speed")

            VoiceChoice(title: "English voice", locale: SpeechVoices.englishLocale,
                        sample: "Hi! How's your day going? Would you like to grab a coffee?",
                        speed: speed, voices: voices, audio: audio)
            Divider()
            VoiceChoice(title: "Spanish voice", locale: SpeechVoices.spanishLocale,
                        sample: "¡Hola! ¿Cómo va tu día? ¿Te gustaría tomar un café?",
                        speed: speed, voices: voices, audio: audio)
            VoiceStatus(audio: audio)
        }
        .task { voices = SpeechVoices.installed() }
        .onReceive(NotificationCenter.default.publisher(for: AVSpeechSynthesizer.availableVoicesDidChangeNotification)) { _ in
            voices = SpeechVoices.installed()
        }
        .onChange(of: speed) { _, _ in audio.clear() }
        .voiceLifecycle(audio)
    }
}

private struct VoiceChoice: View {
    let title: String
    let locale: String
    let sample: String
    let speed: SpeechSpeed
    let voices: [AVSpeechSynthesisVoice]
    let audio: VoiceAudio
    @AppStorage private var identifier: String

    init(title: String, locale: String, sample: String, speed: SpeechSpeed,
         voices: [AVSpeechSynthesisVoice], audio: VoiceAudio) {
        self.title = title
        self.locale = locale
        self.sample = sample
        self.speed = speed
        self.voices = voices
        self.audio = audio
        _identifier = AppStorage(wrappedValue: "", SpeechVoices.preferenceKey(for: locale))
    }

    var body: some View {
        let choices = SpeechVoices.ranked(for: locale, in: voices)
        let selected = Binding(
            get: { choices.contains { $0.identifier == identifier } ? identifier : "" },
            set: { identifier = $0; audio.clear() }
        )
        let previewing = audio.phase == .reference && audio.speechLocale == locale
        Picker(title, selection: selected) {
            Text("Automatic").tag("")
            ForEach(choices, id: \.identifier) { voice in
                Text(SpeechVoices.label(for: voice)).tag(voice.identifier)
            }
        }
        .accessibilityIdentifier("voice-picker-\(locale)")
        .disabled(choices.isEmpty)

        if let voice = SpeechVoices.select(for: locale, from: choices) {
            Text(SpeechVoices.label(for: voice))
                .font(.caption)
                .foregroundStyle(.secondary)
                .accessibilityIdentifier("voice-selected-\(locale)")
        } else {
            Text("No matching system voice is available.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        VoiceButton(title: previewing ? "Stop preview" : "Preview \(title.lowercased())", icon: "speaker.wave.2") {
            audio.speak(sample, locale: locale, speed: speed)
        }
        .accessibilityIdentifier("voice-preview-\(locale)")
        .disabled(choices.isEmpty)
    }
}
