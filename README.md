# FluentUp — Native Language Learning App

FluentUp is an offline-first SwiftUI app for learning English and Spanish on iPhone and Mac. It brings short lessons, spaced vocabulary review, speaking practice, and everyday role-play into one local learning routine.

## Features

- **English and Spanish courses** with 50 lessons per language, linear progression, listening exercises, and practice for missed questions.
- **Speaking and pronunciation** with normal and slow reference speech, temporary recording and replay, optional on-device transcription, and Shadowing Studio.
- **Offline Conversation Studio** with 12 scripted scenarios per language, three difficulty settings, editable replies, and sessions that can be resumed or reviewed.
- **Real-Life Missions and vocabulary review** with branching scenarios and scheduled flashcards.
- **Learning progress** with daily plans, challenges, XP, streaks, achievements, and a weekly activity review. Progress stays on the device and is tracked separately for each language.

## Stack and architecture

Swift and SwiftUI provide the app and the native navigation for each platform. SwiftData stores learner progress locally. AVFoundation provides recording, playback, and speech synthesis. Apple’s Speech framework handles optional on-device recognition. Swift Charts renders learning activity.

| Path | Responsibility |
| --- | --- |
| `FluentUp/App` | Startup, onboarding selection, and iOS tab or Mac sidebar navigation |
| `FluentUp/Features` | Lessons, review, speaking, missions, and progress screens |
| `FluentUp/Core` | SwiftData models, audio lifecycle, and shared SwiftUI components |
| `LearningCore` | Local Swift package for content, progress rules, and the offline conversation engine |
| `FluentUpUITests`, `FluentUpMacUITests`, `Tests` | UI, storage, and migration checks |

## Run locally

Verified on Apple Silicon with **macOS 15.7.4**, **Xcode 16.1**, Apple Swift 6.0.2, iOS Simulator 18.1, and the macOS 15.1 SDK. The deployment targets are **iOS 17** and **macOS 14**.

1. Once the repository URL is available, clone it and open the shared Xcode project.

   ```sh
   git clone https://github.com/YOUR-GITHUB-OWNER/FluentUp.git
   cd FluentUp
   open FluentUp.xcodeproj
   ```

2. Select **FluentUp** and an installed iPhone simulator, then press **Cmd + R**.
3. For the native Mac app, select **FluentUp macOS** and **My Mac**, then press **Cmd + R**.

Xcode resolves `LearningCore` from this repository. The local simulator build uses no backend credentials. Physical iPhone installation requires an authorized signing team and a paired device.

## Testing

```sh
swift test --package-path LearningCore
xcodebuild -project FluentUp.xcodeproj -scheme FluentUp -configuration Debug \
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro Max,OS=18.1' test
bash Tests/check-speaking-storage.sh
```

The simulator command assumes the verified runtime is installed. In Xcode, use **Cmd + U** with **FluentUp** for iPhone UI tests or **FluentUp macOS** for Mac UI tests. The storage harness creates isolated test data and exercises upgrades from older schemas, relaunches, and language-scoped records.

## Screenshots

Captured on an iPhone 16 Pro Max simulator with test learner data.

| Home | Learn |
| --- | --- |
| <img src="Screenshots/home.png" width="215" alt="Home dashboard with progress and daily goal"> | <img src="Screenshots/learn.png" width="215" alt="English lesson path with completed and available lessons"> |

| Speak | Conversation Studio | Achievements |
| --- | --- | --- |
| <img src="Screenshots/speak.png" width="215" alt="Speak tab with offline speaking activities"> | <img src="Screenshots/conversation-studio.png" width="215" alt="Conversation Studio with an offline restaurant dialogue"> | <img src="Screenshots/achievements.png" width="215" alt="Achievements and their unlock criteria"> |

## Limitations and project status

Conversation Studio recognizes a limited range of responses through offline scripts. Live AI tutoring is unavailable. Pronunciation feedback compares recognized words and offers practice guidance. Physical-device audio quality, accessory routing, and interruptions still need hardware testing.

FluentUp is a **portfolio project with active development paused after final stabilization**. The app has no public distribution build. Possible future work includes optional AI tutoring, additional languages, and opt-in cloud synchronization.

[Architecture](ARCHITECTURE.md) · [Development notes](DEVELOPMENT.md) · [Privacy](PRIVACY.md) · [Physical-device test plan](Documentation/Physical-Device-Test-Plan.md)
