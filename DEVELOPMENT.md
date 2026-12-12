# Development

- Verified toolchain is Xcode 16.1 and Apple Swift 6.0.2, with iOS and Simulator 18.1 SDKs.
- The checked-in Xcode project uses an in-repository Swift package with no third-party dependencies.
- Run `swift test --package-path LearningCore` on the Mac. Exercise catalog IDs, answer validation, and date calculations have automated coverage.
- For runtime QA, launch fresh and complete onboarding, answer both question types, confirm mistake review, relaunch to confirm persistence, and switch languages to check progress isolation. Test the same flow in airplane mode. Exercise dark appearance, accessibility text sizes, VoiceOver, and a small iPhone.
- Future prerequisites include the Apple signing team and App Store Connect products, an approved backend environment, and approved server-side speech and AI credentials. Collect quality and latency data before selecting acoustic assessment technology.

## Phase 1 verification

- Xcode loaded the project and resolved LearningCore. All three package tests passed.
- A macOS smoke check saved and reopened both language plans and an English lesson attempt after switching the active language to Spanish.
- The Swift app sources compiled and linked for arm64 iPhone and arm64 iPhone Simulator with the 18.1 SDKs and an iOS 17.0 deployment target.
- Xcode scheme builds and asset catalog compilation were blocked by the missing iOS platform/runtime on the verification Mac. Install a compatible runtime and run the QA flow above to verify packaged assets, app launch, and accessibility.

## Local voice practice QA

Run the **FluentUp** scheme’s Test action on a dedicated iPhone simulator. The UI tests create or reuse a guest profile, complete a starter lesson, and reset microphone permission on that test device. Run the standalone **LearningCore** package scheme for the simulator unit tests, or use `swift test --package-path LearningCore` on macOS.

Use a physical iPhone to check intelligible input, synthesized voice quality, on-device recognition for each locale, Bluetooth routing, and interruptions from another audio app. Recognition availability depends on the device and locale. The app requires local processing, so replay remains available when a recognizer or language model is unavailable. No backend configuration is needed for listening exercises, scripted prompts, recording, or replay.

The iPhone 16 Pro (iOS 18.1) build passed. LearningCore passed five tests on both macOS and the simulator. Simulator UI tests passed the Home shortcuts, course switching, saved lesson resume, per-language progress, microphone denial, and synthesized reference playback. The recording and user-audio replay/transcription test was skipped after the simulator could not open the Mac microphone. The app stayed responsive and showed an audio setup error.

## Phase 3 conversation verification

The native arm64 Debug build installed and launched on the iPhone 16 Pro simulator. LearningCore passed 12 tests, including seven conversation state and service tests. The two selected UI tests passed for offline Spanish chat with a difficulty change and for synthesized reference playback. The shipped configuration has no live endpoint. See the [conversation backend contract](Documentation/Conversation-Backend.md) for staging and activation requirements.

## Phase 4 learning verification

The arm64 Debug build resolved the local package, built cleanly, and launched on iPhone 16 Pro and iPhone 16 Pro Max simulators. The iPhone 16 Pro update preserved its existing lesson attempt and added the StudyReview table. LearningCore passed 17 tests. Simulator UI checks cover lesson resume, XP through return to Home, flashcard persistence, focused mistake retry, language switching, scripted conversation, synthesized playback, and microphone denial. Six UI checks passed. The microphone capture and recognition test is excluded from this simulator run.

## Phase 6 course expansion

Each language has 50 lessons in 20 units. The 30 added lessons per language follow the original path, keeping the original IDs, order, and exercise data. Home and Learn derive milestones from saved lesson attempts. The SwiftData schema and LearningCore manifest are unchanged.

The clean native arm64 Debug build launched on the iPhone 16 Pro Max. All 19 LearningCore tests and eight UI tests passed. On the isolated Pro Max, the UI suite completed two lessons, confirmed the next unlock and XP, relaunched with the saved unit milestone, and checked separate English and Spanish progress. It also exercised recording, playback, the transcription availability flow, and both appearances.
