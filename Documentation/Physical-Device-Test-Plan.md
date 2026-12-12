# FluentUp physical-device test plan

## Record each run

| Field | Value |
| --- | --- |
| Tester and date | |
| App version, build, and source revision | |
| Xcode and SDK used to install | |
| Device model and OS version | |
| Install type | Fresh installation / in-place upgrade |
| Audio route and system voice | |
| Network state and recognition availability | |
| Result key | Pass / Fail / Blocked / Not run |

Use an authorized test device with a test installation and disposable learning data. Keep a previous-build installation for the upgrade test. Record expected and observed behavior, exact reproduction steps, and a redacted screenshot if needed. Keep recordings and transcripts out of feedback unless the tester explicitly agrees to share them.

## Physical iPhone

Connect and unlock the iPhone. Pair it in Xcode if prompted, enable Developer Mode as required by the device, then build and run the `FluentUp` scheme using an approved development team. Use both English and Spanish. Use the existing bundle ID for the upgrade check and keep the previous installation in place. [Run on a physical device](https://developer.apple.com/documentation/xcode/running-your-app-on-simulated-or-physical-devices) · [Developer Mode](https://developer.apple.com/documentation/xcode/enabling-developer-mode-on-a-device)

| ID | Test | Expected result | Result / notes |
| --- | --- | --- | --- |
| I01 | Install and launch a fresh Debug build on an authorized iPhone. | App opens to onboarding without asking for audio permissions. | |
| I02 | Complete onboarding, select English and A2, set a daily goal. | Home shows the selected language, proficiency, and goal. The available starter course begins at A1. | |
| I03 | Complete the first lesson and revisit it. | Completion and XP are shown, the next lesson unlocks, and an identical replay does not award duplicate XP. | |
| I04 | Review a vocabulary card and complete a mission. | The card follows its review schedule. Mission progress restores after exiting, and completion XP is awarded once. | |
| I05 | Deny microphone permission when prompted. Return to the exercise. | A denial message appears and the app returns to an inactive recording state. Reference audio and text practice remain available. | |
| I06 | Enable microphone permission in Settings. In-app, record a recognizable phrase, stop, and replay. Repeat. | Recording starts only after the tap and visibly stops. Playback contains the latest take, and repeat takes work without a stuck recorder. | |
| I07 | Enable Speech Recognition and transcribe a saved take. Repeat with speech permission disabled and with a locale that lacks on-device recognition, if available. | Supported recognition produces text for review. Denial or unavailability leaves an explanation and replay remains available. Studio never submits automatically. | |
| I08 | Listen to English and Spanish reference speech at normal and slow speeds. Choose another installed voice, preview it, and relaunch. | The expected language and installed voice play clearly. Slow playback is intelligible, and preferences persist. | |
| I09 | Open Shadowing Studio. Compare the reference and your recording using A/B playback. | The selected source plays alone. Leaving the exercise clears temporary takes. | |
| I10 | Open Pronunciation Coach and work through a phrase in each language. | Reference and hints match the selected language. Transcript feedback describes word recognition. | |
| I11 | Open Conversation Studio, explicitly submit a typed or edited response, leave, resume, and complete the session. | An offline partner responds to supported replies. The conversation resumes and completed history is available for review. | |
| I12 | Complete a daily challenge, open Achievements and Learning Insights, then relaunch. | The challenge remains complete for the same local day. Achievements and activity counts come from the saved actions. | |
| I13 | Switch to Spanish, perform a lesson or review, then switch back to English. | Each language shows its own progress, challenges, and conversation history. | |
| I14 | Install an approved newer build over an older build with progress, then relaunch. | Prior XP, vocabulary, missions, and Studio history remain readable. | |
| I15 | Enable Airplane Mode and turn off Wi-Fi during a test session. Try lessons, vocabulary, missions, local recording, and Studio. | Local learning and typed scripted practice remain usable. Installed voices and supported local recognition determine speech availability. | |
| I16 | Test calendar rollover and a timezone change in a disposable test profile. | The same civil day retains its challenges. The next local day has its own progress snapshot. | |
| I17 | Repeat the main controls with VoiceOver, a large text setting, and Reduce Motion. | Actions remain reachable, controls announce their state, and the keyboard can be dismissed without clearing a Studio draft. | |

## Physical audio routes and interruptions

Use a built-in microphone and speaker, a Bluetooth headset with a microphone, and a wired headset where the device supports one. Check Control Center and iOS route indicators to identify the active route. Listen to a disposable phrase on each route. Record the actual route separately for playback and recording because iOS may switch a Bluetooth device between stereo playback and hands-free recording.

| ID | Action | Expected result | Result / notes |
| --- | --- | --- | --- |
| A01 | Record, replay, and play a reference through each available route. | Audio reaches the selected route, the chosen input produces a usable take, and the controls report the right state. | |
| A02 | Disconnect a wired or Bluetooth device during playback and separately during recording. Reconnect and start again. | FluentUp stops the interrupted operation and preserves the ability to retry. An interrupted take is discarded. | |
| A03 | Switch output to an available route without disconnecting the old route. | iOS routes audio consistently with its output selection. If audio is interrupted, the app returns to usable controls. | |
| A04 | Receive and answer a test call during a recording, then repeat during playback. | Recording or playback stops as the app is interrupted. Returning to FluentUp requires a fresh user action to start audio again. | |
| A05 | Background or lock the phone during a take, then return. | The recording stops. It does not start again when the app returns to the foreground. | |
| A06 | While a recording is active, leave the exercise and reopen it. Repeat with a short interrupted take and a normal take. | The old take cannot be replayed, the recording state is cleared, and a new take can be saved and replayed. | |

## Native Mac

| ID | Action | Expected result | Result / notes |
| --- | --- | --- | --- |
| M01 | Launch the `FluentUp macOS` build and resize its window to minimum size and back. | Sidebar and the learner actions remain reachable. Long text can wrap and content can scroll. | |
| M02 | Scroll Home, Learn, Speak, Studio, and Insights with a wheel or trackpad. Navigate using Tab and Shift-Tab and test VoiceOver reading order. | Offscreen content is reachable and controls have visible focus and meaningful spoken labels. | |
| M03 | Deny microphone access, then enable it through System Settings. Record and replay using actual hardware. | The denial path remains usable and permission recovery allows recording, stopping, and replay. | |
| M04 | Finish a lesson and a Studio session, quit, and relaunch. | XP, lesson completion, and conversation history remain locally available. | |
| M05 | Switch between built-in and available external inputs and outputs during practice. | Active controls match the audio operation. Testers can recover after a route loss. | |

Phase 14 hardware status is recorded in [Beta readiness](Beta-Readiness.md). Empty result cells mean the manual case has yet to be performed.
