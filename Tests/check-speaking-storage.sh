#!/bin/bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
scratch="$(mktemp -d)"
export TMPDIR="$scratch"
trap 'rm -rf "$scratch"' EXIT
derived="${1:-$scratch/DerivedData}"

if [[ $# -eq 0 ]]; then
    xcodebuild -project "$root/FluentUp.xcodeproj" -scheme 'FluentUp macOS' \
        -destination 'platform=macOS,arch=arm64' -derivedDataPath "$derived" build
fi

objects=("$derived"/Build/Intermediates.noindex/LearningCore.build/Debug/LearningCore.build/Objects-normal/arm64/*.o)
xcrun swiftc -target arm64-apple-macos14.0 -D DEBUG \
    -module-cache-path "$scratch/ModuleCache" -I "$derived/Build/Products/Debug" \
    "$root/FluentUp/Core/LocalData.swift" "$root/FluentUp/Core/SmartProgress.swift" \
    "$root/FluentUp/Core/SpeakingHistory.swift" "$root/FluentUp/Core/ConversationStudioRecord.swift" \
    "$root/FluentUp/Core/DailyLearningRecord.swift" \
    "$root/Tests/SpeakingStorageCheck.swift" \
    "${objects[@]}" -o "$scratch/storage-check"

export FLUENTUP_UI_TEST_STORE="$(uuidgen)"
for step in seed write delete verify; do
    "$scratch/storage-check" "$step"
done

export FLUENTUP_UI_TEST_STORE="$(uuidgen)"
for step in seed-conversations write-conversations delete-conversations verify-conversations; do
    "$scratch/storage-check" "$step"
done

export FLUENTUP_UI_TEST_STORE="$(uuidgen)"
for step in seed-daily write-daily verify-daily verify-calendar-rollover; do
    "$scratch/storage-check" "$step"
done
