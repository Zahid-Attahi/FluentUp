# Privacy

The guest build persists course choice, level, goals, appearance, daily target, lesson results, and unfinished lesson answers locally. Device backups may include persisted learning data depending on system settings. Conversation Studio and speaking practice provide language-specific history deletion. A general data export or full-profile deletion control is not implemented. The app sends no analytics.

Recording requests microphone access when the learner taps Record voice. Playback remains available after denial. Each recording is capped at 30 seconds with an on-screen recording indicator. Files live in the device’s temporary directory and are discarded when the learner deletes them, leaves the exercise, or next launches after an unexpected exit. Scripted conversation holds at most eight temporary takes per session. Transcripts remain in memory unless the learner explicitly submits the text in Conversation Studio. Studio saves submitted replies and their scripted responses in local conversation history. Deleting that language’s Studio history removes those saved replies and unfinished sessions.

Transcribe on device requests separate speech-recognition authorization where local recognition is supported. The app requires on-device processing and provides replay and written prompts when transcription is unavailable. The app has no audio upload or cloud recognition path. [Apple on-device requirements](https://developer.apple.com/documentation/speech/sfspeechrecognitionrequest/requiresondevicerecognition)

Future cloud processing needs a reviewed retention policy, explicit approval, and a published disclosure before upload. Keep any model-training permission separate and optional.

Launch is planned for adults. Review age eligibility, storefronts, privacy disclosures, retention, processors, and consumer rights with counsel. Review in-app policy access and account deletion before submission. [Apple App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
