import AVFoundation
import Observation
import Speech

@MainActor
@Observable final class VoiceAudio: NSObject, AVAudioRecorderDelegate, AVAudioPlayerDelegate, AVSpeechSynthesizerDelegate {
    enum Phase: Equatable {
        case idle, requesting, preparing, recording, transcribing, reference, replay
    }

    enum SpeechPurpose { case reference, tutor }

    struct Notice {
        let message: String
        var settings = false
    }

    struct Take: Identifiable {
        let id = UUID()
        let url: URL
    }

    private(set) var phase = Phase.idle
    private(set) var lastTake: Take?
    private(set) var transcript: String?
    private(set) var hasUncertainTranscript = false
    private(set) var transcriptionRevision = 0
    private(set) var notice: Notice?
    private(set) var replayURL: URL?
    private(set) var speechPurpose: SpeechPurpose = .reference
    private(set) var spokenMessageID: UUID?
    private(set) var speechLocale: String?
    private(set) var speechSpeed: SpeechSpeed?
    var spokenText: String? { utterance?.speechString }
    private var recorder: AVAudioRecorder?
    private var player: AVAudioPlayer?
    private var synthesizer: AVSpeechSynthesizer?
    private var utterance: AVSpeechUtterance?
    private var recognition: SFSpeechRecognitionTask?
    private var recognizer: SFSpeechRecognizer?
    private var timeout: Task<Void, Never>?
    private var operation = UUID()
    #if os(iOS)
    private var ownsSession = false
    #endif
    private var files: Set<URL> = []
    private var isVisible = false
    private static weak var activeAudio: VoiceAudio?

    func appear() { isVisible = true }

    func disappear() {
        isVisible = false
        clear()
    }

    private func claimAudio() {
        if let other = Self.activeAudio, other !== self { other.interrupt() }
        Self.activeAudio = self
    }

    private static var folder: URL {
        FileManager.default.temporaryDirectory.appending(path: "FluentUpVoice", directoryHint: .isDirectory)
    }

    static func clearAbandonedTakes() {
        try? FileManager.default.removeItem(at: folder)
    }

    var canSwitchExercise: Bool {
        phase == .idle || phase == .reference || phase == .replay
    }

    func recordingLevel() -> Float? {
        guard phase == .recording, let recorder, recorder.isRecording else { return nil }
        recorder.updateMeters()
        let decibels = recorder.averagePower(forChannel: 0)
        return min(1, max(0, (decibels + 55) / 55))
    }

    func record(keepingPrevious: Bool) async {
        guard isVisible, canSwitchExercise else { return }
        stopEffects()
        claimAudio()
        notice = nil
        phase = .requesting
        let request = operation
        let allowed = await AVAudioApplication.requestRecordPermission()
        guard request == operation else { return }
        guard allowed else {
            fail("Microphone access is off. You can enable it in Settings or keep using the reference audio.", settings: true)
            return
        }

        let url = Self.folder.appending(path: "\(UUID().uuidString).m4a")
        do {
            try FileManager.default.createDirectory(at: Self.folder, withIntermediateDirectories: true)
            try activate(.playAndRecord)
            phase = .preparing
            timeout = Task { [weak self] in
                do { try await Task.sleep(for: .seconds(10)) } catch { return }
                guard let self, self.operation == request else { return }
                self.stopEffects()
                self.fail("Recording couldn’t start. Check your microphone connection and try again.")
            }

            // Audio device setup can block while the system negotiates access to an input.
            let prepared = try await Task.detached(priority: .userInitiated) {
                try PreparedRecorder(url: url)
            }.value
            guard request == operation else {
                try? FileManager.default.removeItem(at: url)
                return
            }
            timeout?.cancel()
            timeout = nil
            let recorder = prepared.recorder
            recorder.delegate = self
            recorder.isMeteringEnabled = true
            self.recorder = recorder
            guard recorder.record(forDuration: 30), recorder.isRecording else { throw AudioIssue.couldNotStart }
            phase = .recording
            transcript = nil
            hasUncertainTranscript = false
            if !keepingPrevious {
                for previous in files { try? FileManager.default.removeItem(at: previous) }
                files.removeAll()
            }
            lastTake = nil
        } catch {
            try? FileManager.default.removeItem(at: url)
            guard request == operation else { return }
            stopEffects()
            fail("Recording couldn’t start. Check your microphone connection and try again.")
        }
    }

    func cancelPreparation() {
        guard phase == .preparing else { return }
        stopEffects()
    }

    // Ownership transfers to the main actor after device setup; the worker never starts capture.
    private struct PreparedRecorder: @unchecked Sendable {
        let recorder: AVAudioRecorder

        init(url: URL) throws {
            let settings: [String: Any] = [
                AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 24_000,
                AVNumberOfChannelsKey: 1, AVEncoderBitRateKey: 48_000
            ]
            recorder = try AVAudioRecorder(url: url, settings: settings)
            guard recorder.prepareToRecord() else { throw AudioIssue.couldNotStart }
        }
    }

    func finishRecording() {
        guard let recorder, phase == .recording else { return }
        completeRecording(at: recorder.url, successfully: true)
    }

    func transcribe(_ take: Take, locale: String) async {
        guard isVisible, phase == .idle, files.contains(take.url) else { return }
        notice = nil
        transcript = nil
        hasUncertainTranscript = false
        guard let recognizer = SFSpeechRecognizer(locale: Locale(identifier: locale)),
              recognizer.supportsOnDeviceRecognition else {
            fail("On-device speech recognition is unavailable for this language on this device. You can still replay your recording.")
            return
        }

        claimAudio()
        phase = .requesting
        operation = UUID()
        let requestID = operation
        let authorization = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { continuation.resume(returning: $0) }
        }
        guard requestID == operation else { return }
        guard authorization == .authorized else {
            fail("Speech recognition access is unavailable. You can still replay your recording.",
                 settings: authorization == .denied)
            return
        }
        guard recognizer.isAvailable else {
            fail("On-device speech recognition is temporarily unavailable. Try again later.")
            return
        }
        let request = SFSpeechURLRecognitionRequest(url: take.url)
        request.requiresOnDeviceRecognition = true
        request.shouldReportPartialResults = false
        phase = .transcribing
        self.recognizer = recognizer
        recognition = recognizer.recognitionTask(with: request) { [weak self] result, error in
            let finalText = result?.isFinal == true ? result?.bestTranscription.formattedString : nil
            let confidence = result?.bestTranscription.segments.map(\.confidence).filter { $0 > 0 } ?? []
            let uncertain = !confidence.isEmpty && confidence.reduce(0, +) / Float(confidence.count) < 0.55
            let failed = error != nil
            Task { @MainActor [weak self] in
                guard let self, self.operation == requestID else { return }
                if let finalText, !finalText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    self.stopEffects()
                    self.transcript = finalText
                    self.hasUncertainTranscript = uncertain
                    self.transcriptionRevision += 1
                } else if failed || finalText != nil {
                    self.stopEffects()
                    self.fail("Speech couldn’t be recognized. Try speaking clearly and recording again.")
                }
            }
        }
        timeout = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(20)) } catch { return }
            guard let self, self.operation == requestID else { return }
            self.stopEffects()
            self.fail("Speech recognition took too long. Try again or replay your recording.")
        }
    }

    func speak(_ text: String, locale: String, purpose: SpeechPurpose = .reference,
               messageID: UUID? = nil, speed: SpeechSpeed? = nil) {
        guard isVisible, canSwitchExercise else { return }
        let speed = speed ?? SpeechVoices.preferredSpeed()
        if phase == .reference, spokenMessageID == messageID, speechLocale == locale,
           speechSpeed == speed, utterance?.speechString == text {
            stopEffects()
            return
        }
        stopEffects()
        notice = nil
        let choices = SpeechVoices.ranked(for: locale, in: SpeechVoices.installed())
        guard let voice = SpeechVoices.select(for: locale, from: choices) else {
            fail("A reference voice for this language is unavailable. Check your installed system voices.")
            return
        }
        do {
            claimAudio()
            try activate(.playback)
            let synthesizer = AVSpeechSynthesizer()
            synthesizer.delegate = self
            let utterance = SpeechVoices.utterance(text, voice: voice, speed: speed)
            speechSpeed = speed
            speechLocale = locale
            self.synthesizer = synthesizer
            self.utterance = utterance
            speechPurpose = purpose
            spokenMessageID = messageID
            phase = .reference
            synthesizer.speak(utterance)
        } catch {
            stopEffects()
            fail("Reference audio couldn’t play. Try again.")
        }
    }

    func replay(_ take: Take) {
        guard isVisible, canSwitchExercise, files.contains(take.url) else { return }
        if phase == .replay, replayURL == take.url { stopEffects(); return }
        stopEffects()
        notice = nil
        do {
            claimAudio()
            try activate(.playback)
            let player = try AVAudioPlayer(contentsOf: take.url)
            self.player = player
            player.delegate = self
            guard player.play() else { throw AudioIssue.couldNotStart }
            replayURL = take.url
            phase = .replay
        } catch {
            stopEffects()
            fail("Your recording couldn’t play. Try recording again.")
        }
    }

    func discard(_ take: Take) {
        if replayURL == take.url { stopEffects() }
        files.remove(take.url)
        try? FileManager.default.removeItem(at: take.url)
        if lastTake?.id == take.id { lastTake = nil }
    }

    func clear() {
        stopEffects()
        for url in files { try? FileManager.default.removeItem(at: url) }
        files.removeAll()
        lastTake = nil
        transcript = nil
        hasUncertainTranscript = false
        notice = nil
    }

    func stopPlayback() {
        if phase == .reference || phase == .replay { stopEffects() }
    }

    func interrupt() {
        guard phase != .idle else { return }
        stopEffects()
        fail("Audio was interrupted. Tap a control when you’re ready to continue.")
    }

    private enum AudioMode { case playAndRecord, playback }

    private func activate(_ mode: AudioMode) throws {
        #if os(iOS)
        let category: AVAudioSession.Category = mode == .playAndRecord ? .playAndRecord : .playback
        let session = AVAudioSession.sharedInstance()
        // Respect the selected input while recording. Reference audio and replay use the playback category.
        let options: AVAudioSession.CategoryOptions = mode == .playAndRecord ? [.allowBluetooth] : []
        try session.setCategory(category, mode: .default, options: options)
        try session.setActive(true)
        ownsSession = true
        #endif
    }

    private func stopEffects() {
        if Self.activeAudio === self { Self.activeAudio = nil }
        operation = UUID()
        timeout?.cancel()
        timeout = nil
        recognition?.cancel()
        recognition = nil
        recognizer = nil
        if let recorder {
            recorder.delegate = nil
            recorder.stop()
            try? FileManager.default.removeItem(at: recorder.url)
            self.recorder = nil
        }
        player?.delegate = nil
        player?.stop()
        player = nil
        synthesizer?.delegate = nil
        synthesizer?.stopSpeaking(at: .immediate)
        synthesizer = nil
        utterance = nil
        spokenMessageID = nil
        speechSpeed = nil
        speechLocale = nil
        replayURL = nil
        #if os(iOS)
        if ownsSession {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            ownsSession = false
        }
        #endif
        phase = .idle
    }

    private func fail(_ message: String, settings: Bool = false) {
        if Self.activeAudio === self { Self.activeAudio = nil }
        phase = .idle
        notice = Notice(message: message, settings: settings)
    }

    private func completeRecording(at url: URL, successfully: Bool) {
        guard let recorder, recorder.url == url else { return }
        recorder.delegate = nil
        recorder.stop()
        self.recorder = nil
        stopEffects()
        if successfully, let clip = try? AVAudioPlayer(contentsOf: url), clip.duration >= 0.15 {
            files.insert(url)
            lastTake = Take(url: url)
        } else {
            try? FileManager.default.removeItem(at: url)
            fail("The recording was too short or couldn’t be saved. Try again.")
        }
    }

    nonisolated func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool) {
        let url = recorder.url
        Task { @MainActor [weak self] in
            self?.completeRecording(at: url, successfully: flag)
        }
    }

    nonisolated func audioRecorderEncodeErrorDidOccur(_ recorder: AVAudioRecorder, error: Error?) {
        audioRecorderDidFinishRecording(recorder, successfully: false)
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        let identity = ObjectIdentifier(player)
        Task { @MainActor [weak self] in
            guard let self, let player = self.player, ObjectIdentifier(player) == identity else { return }
            self.stopEffects()
            if !flag { self.fail("Playback was interrupted. Try playing the recording again.") }
        }
    }

    nonisolated func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
        audioPlayerDidFinishPlaying(player, successfully: false)
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let identity = ObjectIdentifier(utterance)
        Task { @MainActor [weak self] in
            guard let self, let utterance = self.utterance, ObjectIdentifier(utterance) == identity else { return }
            self.stopEffects()
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        speechSynthesizer(synthesizer, didFinish: utterance)
    }

    private enum AudioIssue: Error { case couldNotStart }
}
