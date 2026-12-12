# FluentUp TestFlight preparation

## Current gates

- [ ] Confirm the Apple Developer Program membership and authorized development and distribution teams.
- [ ] Confirm App Store Connect access and the role permitted to create the app record and upload builds.
- [ ] Confirm the iOS app record uses `com.fluentup.ios`. Confirm the separate Mac identity `com.fluentup.macos` only if a Mac beta is planned. Confirm the team owns each intended identifier.
- [ ] Complete the physical iPhone test plan and review any audio, offline, accessibility, and upgrade failures before distribution.
- [ ] Obtain explicit approval before enrolling, changing account settings, uploading, distributing, or inviting testers.

## Update Xcode on this Mac

Apple requires Xcode 26 or later with an iOS 26 SDK for current iOS uploads. This Mac has macOS 15.7.4. Apple lists **Xcode 26.3** with iOS SDK 26.2 as compatible with macOS Sequoia 15.6 or later. Apple lists Xcode 26.4.1 as requiring macOS Tahoe 26.2 or later. Check the compatibility table and upload requirements again on archive day. [Apple upload requirements](https://developer.apple.com/support/upcoming-requirements/) · [Xcode compatibility](https://developer.apple.com/xcode/system-requirements/)

1. Download Xcode 26.3 from [Apple Developer Downloads](https://developer.apple.com/download/all/?q=Xcode%2026.3). Extract it and rename the new app to `Xcode-26.3.app` before placing it in `/Applications`. Keep the existing Xcode 16.1 installation.
2. Open `/Applications/Xcode-26.3.app`, follow its first-launch prompts, and install iOS Simulator support if needed. Confirm the chosen Xcode supports the physical device’s iOS version before pairing it.
3. Verify the new toolchain for this terminal session. This uses a per-command selection.

```sh
DEVELOPER_DIR=/Applications/Xcode-26.3.app/Contents/Developer xcodebuild -version
DEVELOPER_DIR=/Applications/Xcode-26.3.app/Contents/Developer xcodebuild -showsdks
DEVELOPER_DIR=/Applications/Xcode-26.3.app/Contents/Developer xcrun devicectl list devices
```

4. Open `FluentUp.xcodeproj` in Xcode 26.3, rerun tests, then use the authorized team for device signing and the distribution archive.

## Archive and metadata

- [ ] Confirm the approved commit and candidate build number. The current app is `0.1.0 (1)` for iOS 17+ and macOS 14+.
- [ ] Configure signing and provisioning for the approved team. Validate a development-signed install on the test iPhone first.
- [ ] Select `FluentUp` and the generic iOS device destination, then choose **Product → Archive**. Confirm the archive uses the **Release** configuration and the existing bundle ID.
- [ ] Validate the signed archive in Organizer using **Validate App** if available. Review SDK compatibility, bundle identity, signing, provisioning, relevant entitlements, manifest, icons, version, and build number. Organizer validation may contact Apple and requires the authorized account. A simulator build or unsigned device compile is not an upload candidate.
- [ ] Review the shipped privacy manifest, privacy labels and policy URL against actual recording, local recognition, backups, and submitted Studio history. Review export compliance answers against the shipped binary and any applicable exemptions. [App Store Connect privacy](https://developer.apple.com/help/app-store-connect/manage-app-information/manage-app-privacy/) · [Export compliance](https://developer.apple.com/help/app-store-connect/manage-app-information/overview-of-export-compliance/)
- [ ] Enter an approved beta app description, “What to Test” notes, and a monitored feedback email. Use [draft release notes](Beta-Release-Notes.md) as a starting point.
- [ ] Define an internal tester group of authorized App Store Connect users. If external testing is planned, prepare the review contact and beta test information, and allow for TestFlight App Review. [Internal testers](https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-internal-testers/) · [External testers](https://developer.apple.com/help/app-store-connect/test-a-beta-version/invite-external-testers/)
- [ ] Release owner approves the exact archive, tester group, and timing before any upload or invitation.
