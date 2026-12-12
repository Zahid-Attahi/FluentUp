# Conversation backend contract

FluentUp ships with `UnconfiguredConversationService`. The app opens directly into offline scripted practice. Activating the live tutor requires a reviewed first-party backend, user authentication, and an explicit opt-in in the conversation settings. Provider credentials belong in the backend’s secret store.

## First-party endpoint

`POST /v1/conversations/reply` over HTTPS. Use an app-owned endpoint supplied by trusted app configuration. The app sends `Authorization: Bearer <short-lived user session token>`, `Idempotency-Key: <request UUID>`, and JSON. The same UUID appears in the body as `request_id`.

```json
{
  "request_id": "1D5E7745-56DF-4CEF-AF30-B772F8B74E1B",
  "language": "spanish",
  "scenario": "cafe",
  "difficulty": "intermediate",
  "feedback": true,
  "turns": [
    { "role": "learner", "text": "Quisiera un café." }
  ]
}
```

The language IDs are `english` and `spanish`. The scenario IDs are `intro`, `cafe`, and `directions`. Difficulty is `beginner`, `intermediate`, or `advanced`. The app sends at most 12 chronological text turns, ending with a learner turn. Each turn must be nonblank and at most 2,400 UTF-8 bytes. The app retains recordings and transcribes locally, then sends only text the learner chooses to submit and recent conversation text.

A successful response uses HTTP 200 and `Content-Type: application/json`. Return the request UUID, a nonblank tutor reply, and zero to six feedback items. Return an empty feedback array when the learner disables feedback. Reply and feedback text have the same 2,400-byte field limit. The client rejects responses over 32 KiB.

```json
{
  "request_id": "1D5E7745-56DF-4CEF-AF30-B772F8B74E1B",
  "text": "¿Lo quieres para aquí o para llevar?",
  "feedback": [
    {
      "kind": "vocabulary",
      "text": "Para llevar means to go."
    }
  ]
}
```

Feedback kinds are `grammar`, `vocabulary`, and `explanation`. Tutor output is displayed as text and may be spoken using the locale’s installed system voice.

## Failures, retry, and cancellation

| Status or condition | App behavior |
| --- | --- |
| Invalid request, HTTP 400, 413, or 422 | Show an input error and allow the learner to discard the pending response |
| HTTP 401 or 403 | Report the account access issue |
| HTTP 429 | Show a conversation limit and allow manual retry |
| HTTP 5xx, transport failure, or timeout | Keep the pending learner turn available for manual retry |
| Unexpected status, content type, payload, or UUID | Reject the reply and show a response error |
| Cancel, navigate away, or background the app | Cancel the client request and ignore late replies |

Retries reuse the original UUID and immutable request body. The backend must make each UUID idempotent per authenticated user and reject reuse with a different body. Client cancellation does not guarantee cancellation of upstream provider work. Propagate cancellation when possible and enforce server-side request and provider timeouts and cost limits.

The client uses a bounded ephemeral URLSession, rejects redirects, and disables persistent cookies and caching. It never needs a provider key. The token supplier is an integration point for FluentUp’s authenticated session.

## Before activation

- Configure the first-party host and supply `BackendConversationService` to the conversation screen only after authentication and feature enablement.
- Validate tokens, authorize live access, validate the request body independently, and apply per-user rate limits, concurrency limits, and provider spend limits.
- Keep system instructions, model selection, and provider credentials server-side. Treat transcripts and tutor output as untrusted text. Validate the output contract and review conversation safety.
- Publish the privacy disclosure and retention policy. Avoid logging raw transcripts, request bodies, and credentials. Confirm provider data-use terms and deletion obligations.
- Verify the contract against a staging service, including idempotency, failure recovery, cancellation, privacy behavior, Spanish and English quality, and real-device voice latency.
