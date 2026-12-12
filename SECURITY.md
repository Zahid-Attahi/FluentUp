# Security

The guest build stores learning data inside the app sandbox and has no network service, login tokens, or external SDK dependencies. Voice files are temporary and speech recognition requires on-device processing. Microphone and speech permissions are requested separately in context. Verify file protection, backups, privacy disclosures, and storage migration behavior on hardware before distribution.

For cloud work, keep credentials in managed server secrets, store refresh credentials in Keychain, and validate token issuer, audience, lifetime, and identity at the API. Enforce RLS and least privilege. Bind upload grants to owner, object, size, and short expiration. Redact secret material, transcripts, and audio from logs. Apply bounded request sizes, timeouts, and atomic quota checks. Validate structured AI responses and keep provider adapters outside authorization boundaries.

Before release, test cross-account access, invalid input, expired sessions, purchase replay or bypass, quota concurrency, signed upload authorization, backups, deletion, and sensitive-data leakage. Review storage, network, authentication, and privacy controls with [OWASP MASVS](https://mas.owasp.org/MASVS/).
