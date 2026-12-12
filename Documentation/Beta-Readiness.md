# FluentUp beta readiness

## Phase 14 — physical-device and TestFlight preparation

**Assessment: Blocked by configuration or hardware requirements.** Local builds and release checks are available. A connected iPhone, a compatible archive toolchain, and an authorized signing setup are still required.

| Check | Phase 14 finding |
| --- | --- |
| Host | Apple Silicon with macOS 15.7.4. |
| Toolchain | Xcode 16.1 (16B40), selected at `/Applications/Xcode.app/Contents/Developer`. SDKs include iOS 18.1 and macOS 15.1. The latest installed iPhone simulator runtime is iOS 18.1. |
| Physical iPhone | Xcode and USB inventory showed no available iPhone. The physical test plan is ready and its result cells are blank. |
| TestFlight SDK | The installed Xcode is below Apple’s current floor of Xcode 26 with an iOS 26 SDK. The checklist gives a side-by-side Xcode 26.3 setup for this Mac. [Apple upload requirements](https://developer.apple.com/support/upcoming-requirements/) · [Xcode compatibility](https://developer.apple.com/xcode/system-requirements/) |
| Signing | iOS uses automatic signing with no team set in the shared project. The local keychain search reported zero valid code-signing identities. The Mac Release app uses local ad-hoc signing and has no team identifier. Account membership, app-record access, development provisioning, and distribution signing remain unverified. |
| App identity | `com.fluentup.ios` (iOS 17+) and `com.fluentup.macos` (macOS 14+), both version 0.1.0 build 1. |
| Release audit | Both bundles contain the privacy manifest, app icons and permission descriptions. The 1024-pixel iOS and Mac icons have no alpha channel. The Mac app uses sandbox and microphone entitlements. No background audio mode, learner-speech debug logging, audio upload, or configured live provider was found in the active app. |
| Local build | iPhone simulator and native Mac Debug and Release configurations build for arm64. An unsigned generic iOS Release also compiles for arm64. A signed archive and App Store Connect validation remain pending. |

### Audio and native Mac checks

- The iOS recording category enables Bluetooth hands-free routing. Phase 14 removed the recording-time speaker override so iOS can select the route. Reference audio and replay continue to use the playback category. Device testing still needs to cover user-selected routes, Bluetooth profile changes, wired input and output, and incoming calls. [Apple audio routing options](https://developer.apple.com/documentation/avfaudio/avaudiosession/categoryoptions-swift.struct/defaulttospeaker.md)
- The app stops active audio when interrupted, backgrounded, or notified that an old iOS audio route became unavailable. It requires an explicit action after returning. A take in progress at interruption is discarded. Local replay, denial states, and repeated recording are covered by simulator tests. Physical microphone input and audible playback require a human check.
- On the native Mac, onboarding opened the dashboard, the Learn view reached its final lesson via accessibility scrolling, and a typed Studio scenario completed and appeared in history. The completed row remained accessible after window zoom and after a process relaunch. The desktop editing control now says “Done editing,” and a manual check confirmed that it retains the text and restores the recording control. A completed Mac lesson retained 30 XP and one completed lesson after relaunch. Comprehensive keyboard-only traversal, VoiceOver, trackpad and wheel scrolling, minimum-size resizing, and physical Mac audio remain manual cases.

The expanded Mac UI test target compiled. XCTest timed out while enabling automation mode before any cases ran. This runner result is separate from the native manual checks.

### Automated verification

| Check | Result |
| --- | --- |
| LearningCore | 40 tests passed. |
| iPhone 16 Pro Max, iOS 18.1 | All 19 cases passed in the full suite, which started before the recording-route correction. Four targeted audio cases passed on the final source, covering permission denial, repeated simulated recording and replay, Shadowing history, and voice preferences. |
| Native macOS UI | Test target built. The runner timed out while enabling automation mode. Zero automated cases executed. |
| SwiftData | Phase 9–11 migration fixtures, vocabulary schedules, speaking and conversation restoration, and persisted challenge timezone and day-rollover checks passed. |
| Final local launches | Debug and Release iPhone simulator builds launched as arm64. Native Mac Debug and Release builds launched. The unsigned arm64 iPhone-device Release compile passed without installation. |

### Release documents

- [Physical-device test plan](Physical-Device-Test-Plan.md)
- [TestFlight checklist and Xcode setup](TestFlight-Checklist.md)
- [Draft beta release notes](Beta-Release-Notes.md)

## Phase 13 — historical audit

### Audit priorities

| Priority | Finding | Evidence |
| --- | --- | --- |
| Release gate | Local Xcode 16.1 can build the app. Its iOS 18.1 SDK falls below Apple’s current iOS upload requirement. | Local toolchain inventory and [Apple’s SDK requirements](https://developer.apple.com/support/upcoming-requirements/) |
| High | Independent audio controllers could compete for one audio session. A pending tap could start an operation after its view disappeared. | All audio screens instantiate their own controller. The shared controller now serializes ownership within the app process and checks view visibility. |
| High | Conversation Studio hid the microphone while the composer had focus without providing a direct keyboard dismissal control. | The composer now offers an explicit control and keeps the typed reply intact. |
| High | The privacy notes described transcripts as temporary without disclosing that submitted Studio replies are saved. | Local SwiftData storage and language-specific history deletion are documented. |
| Medium | Written exercises rejected typographic apostrophes in otherwise correct answers. | A focused regression test covers English contractions and preserves Spanish accents. |
| Medium | Immutable lesson and flashcard lists were allocated repeatedly on frequently used screens. | A local optimized benchmark exercised both languages before and after caching the existing lists. |
| Verification | Physical input, real interruption and route changes, and the complete accessibility matrix still require device testing. | Simulator evidence covers software controls and lifecycle. |

### Local verification

- Run all LearningCore tests and the migration harness. Exercise lesson progression, card scheduling, saved missions, Studio restoration, daily challenge history, streaks, and language isolation.
- Run the complete iPhone 16 Pro Max suite and the native Mac UI suite. Check the XCTest runner separately from application crashes and assertions.
- Verify SwiftUI navigation and scrolling on a small iPhone and at the Mac minimum window size. Review VoiceOver, large text, dark mode, Reduce Motion, and keyboard-only navigation.
- Test physical microphone denial and recovery, short and repeated takes, switching languages during playback, interruption by another app, headphones connecting and disconnecting, and backgrounding while recording. Listen to normal and slow output in English and Spanish using both standard and enhanced voices where available.
- Check a fresh install and an upgrade over a representative Phase 12 data store. Verify lesson XP, missions, vocabulary schedules, achievements, daily challenge snapshots, and Studio deletion after relaunch. Try a local-day rollover and a timezone change on a device test profile.
- Compare cold-launch and navigation traces on representative iPhone and Mac hardware before attributing changes to app startup performance.

### Distribution prerequisites

- Obtain explicit approval for any distribution. Agree on target devices and the build number.
- Build and archive the approved commit with a supported Xcode and SDK. Select the authorized signing team, confirm bundle records and provisioning, and validate the signed archive. Locally signed simulator and Mac builds are development artifacts. [Apple submission requirements](https://developer.apple.com/support/upcoming-requirements/)
- Confirm the final privacy policy and its in-app and App Store Connect link, privacy labels, required-reason API declaration, age rating, support details, and export compliance answers. Verify descriptions against the actual build. [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- Prepare TestFlight build notes, contact details, and the approved tester group. External testing may require TestFlight App Review. [TestFlight](https://developer.apple.com/testflight/)
- Verify signing and distribution entitlements for the native Mac archive. For a Mac App Store or TestFlight build, check Apple’s quarantine-attribute requirement. [Apple submission requirements](https://developer.apple.com/support/upcoming-requirements/)

### Known functional boundaries

FluentUp provides an A1 starter path. Saved proficiency influences recommendations. Conversation Studio uses bounded offline prompts and authored corrections. Apple speech recognition requires a supported on-device recognizer and the learner’s permission. Its text match is not a phonetic assessment. Installed voices affect playback quality. Submitted Studio replies are retained locally until the learner deletes the relevant language’s history.

### Phase 13 observations

- The app retains version 0.1.0 build 1, iOS 17 and macOS 14 deployment targets, and the existing bundle identifiers. The built apps include the supplied icons, permission descriptions, and privacy manifest. The local native Release uses ad-hoc signing with the hardened runtime flag and has no signing team.
- All four local arm64 configurations built and their processes started. Native Mac window automation was unavailable in this session. The Mac XCTest runner returned LocalAuthentication cancellation before executing cases.
- LearningCore passed 40 tests. The SwiftData harness opened Phase 9–11 fixtures and verified prior XP, vocabulary review schedules, speaking records, and saved conversation turns. A persisted challenge kept its original choices across timezones and a separate snapshot opened at the next local midnight.
- The contiguous learner journey passed in about 81 seconds on the iPhone 16 Pro Max simulator. It covered English A2 onboarding, the first A1 lesson and next lesson unlock, a mission, pronunciation and speaking navigation, a typed Studio conversation, vocabulary review, a completed challenge and achievement, Insights, relaunch, and independent Spanish progress.
- The native optimized microbenchmark ran three batches of 20,000 iterations. Each iteration read lesson and flashcard counts for both languages. The median was 1.422 seconds before caching and 0.0024 seconds afterward with identical checksums. This measures lookup work in the benchmark, and leaves startup, memory, and real-device transition performance unmeasured.
- The complete 18-case iPhone 16 Pro Max UI suite passed with no skips. The contiguous journey was built and executed separately after its test was added, bringing Phase 13 to 19 passing iPhone UI cases. The simulated audio case verified permission, recording, replay, transcription availability, and leaving a screen during a second take. The QA container held no temporary audio files at the later inspection.
- On the iPhone SE simulator, Studio text entry, keyboard dismissal, completion, and history passed. The daily plan and Insights test passed after the test driver switched from fast flings to shorter drags on compact screens.
