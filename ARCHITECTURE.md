# Architecture

## Local app

SwiftUI owns screen state, navigation, and presentation. The dependency-free LearningCore package owns course content, answer checking, and calendar calculations. SwiftData persists a guest profile, independent language plans, and append-only completed attempts. After an answer is checked, a versioned app-local draft stores the question, feedback, and elapsed study time until completion. This leaves the existing SwiftData schema intact. Course and exercise IDs are stable across catalog updates. Explicit saves handle failure with a rollback and a retry path. If the store fails to open, the app lets the user retry without replacing their data. All current study features operate offline.

Swift 5 language mode under the Swift 6 toolchain keeps the initial target compatible with Xcode 16.1. Local persistence uses a main-actor model context. Future network and audio I/O should use cancellable asynchronous services, with main-actor updates for UI state.

## Learning path and review

LearningCore contains the course units, stable lesson and exercise IDs, answer grading, progression rules, XP calculation, phrase comparison, and spaced-review schedule. Existing SwiftData lesson attempts and draft keys retain their IDs and format. XP is derived from correct answers in persisted completed attempts at 10 XP per correct exercise.

The app uses the same lesson UI for full lessons and focused retries. A completed full lesson unlocks the first unfinished lesson in its course. Review retries update schedule records without creating lesson attempts or awarding lesson XP. The additive SwiftData StudyReview model retains flashcard and question schedules and completed pronunciation phrases locally. A successful phrase comparison describes recognized words and does not measure acoustic accuracy.

## Local voice practice

VoiceAudio owns session activation, interruption handling, temporary takes, AVFoundation playback, and Speech recognition. SwiftUI drives explicit record, replay, and transcribe actions. LearningCore owns locale-aware prompts and scripted scenarios. The app injects an unconfigured ConversationService and starts in scripted mode. LearningCore contains the chat state, typed request and reply contracts, and an optional authenticated HTTPS client. See [the backend contract](Documentation/Conversation-Backend.md) for activation and server responsibilities. Recording and transcript state stay scoped to the practice session.

## Proposed backend

Supabase Auth and PostgreSQL are the recommended starting point once cloud work is authorized. Relational constraints fit course hierarchies, per-user progress, and transaction-backed entitlement and quota records. PostgreSQL row-level security adds a database authorization layer, with RLS tests required on every exposed user-owned table. Firebase offers native Firestore offline caching and synchronization, but its document-level last-write-wins behavior would require explicit modeling of concurrent progress events. A custom backend offers control over hosting and provider routing while placing identity integrations, patching, and operations on the team. Confirm region, retention, capacity, and pricing before procurement. [Supabase RLS](https://supabase.com/docs/guides/database/postgres/row-level-security) · [Firestore offline behavior](https://firebase.google.com/docs/firestore/manage-data/enable-offline)

Add versioned migrations as features land. Model profiles and preferences against the auth user ID, language plans with a composite user/language key, and courses as language → course → unit → lesson → exercise. Store lesson attempts as append-only events with client-generated UUIDs and server upserts for idempotency. Index attempts by owner, language, and date. Use server revisions for preferences and require rebase on conflicts. Merge attempts by event ID and recompute summaries. Account deletion revokes sessions and removes owned data and pending media. Define sync cursors and deletion tombstones before enabling multi-device writes.

## Proposed AI and commerce boundaries

Use a first-party HTTPS service to authenticate users, reserve per-user and global quota atomically, and route typed requests to separate transcription, synthesis, dialogue, grammar, recommendations, and acoustic-assessment adapters. Require explicit limits for audio duration, upload size, token use, and provider spend. Validate provider outputs as data. Keep privileged tools outside tutor access. Use a pronunciation provider that returns measured acoustic confidence and suppress feedback where its reliability is inadequate. Evaluate representative languages, speakers, noise conditions, and AVFoundation interruption handling on hardware.

Use StoreKit 2 for store product metadata and purchase flows. Backend gates should use server-verified Apple transaction data, with idempotent notification handling and periodic status reconciliation for expiration, revocation, and billing changes.
