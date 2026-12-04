# Accounts and cloud sync: proposed behavior

Status: design only. The current application has no user accounts or cloud sync. Local reminders remain usable without an account or network access. Do not implement account or sync work until this policy is reviewed against the product's deployment and privacy requirements.

## Authentication and access

- Use Firebase Authentication for sign-in (email link/password plus Google sign-in if enabled for the release).
- Require verified identity tokens on every account-scoped API. The NestJS backend validates token signature, issuer, audience, expiry, and subject; Flutter does not send provider AI credentials.
- A user can use all local-only features without signing in. Sign-in is required only to turn on cloud backup/sync.
- Enforce ownership in the backend using the verified token subject. Never accept a client-supplied user ID as authority.
- Use HTTPS outside local development. Add rate limits, abuse controls, and account-scoped authorization before public deployment.

## Data and retention

- First sync scope: user-authored reminders only, including title, optional due time, completion state, and creation/update timestamps. Do not sync chat transcripts, speech, call metadata, recordings, or reminder-extraction source text.
- Keep chat requests transient. Do not persist prompts or replies in the app's account database or application logs. Provider processing is separately governed by the selected provider's current terms and settings.
- Keep reminders until the user deletes them or deletes the account. No automatic expiry is proposed for reminders. Operational backups may retain deleted rows for up to 30 days, must not be queryable by normal app endpoints, and must expire on schedule.
- Collect the minimum operational logs needed for security and reliability; redact message bodies, reminder titles, tokens, and provider keys. Set a documented short expiry (proposed: 30 days) for non-security operational logs and up to 90 days for security audit events.
- Store provider keys only in server-side secret management. Do not store them in account records.

## Sync behavior

- Cloud backup is opt-in and off until the user enables it after sign-in. Clearly show which data types sync before enabling.
- Local data remains available offline. Queue local reminder changes and sync them when connectivity returns; show sync errors and retry without blocking reminder use.
- Give each reminder a stable random ID, an owner ID assigned by the server, and a monotonically increasing version or server change token. Apply idempotent upserts and tombstones so retries do not duplicate records or resurrect deleted ones.
- Resolve edits by last-write-wins using server-issued update timestamps, while preserving a deletion tombstone for at least the backup-retention window. If both devices changed the same reminder, show the conflict and let the user choose which version to keep; never silently discard a newer local edit.
- Do not sync call history or call audio. The app currently does not implement call recording or call-history storage.

## Export, deletion, and account closure

- Provide an in-app export of all cloud-held user data in a documented JSON format. Include reminders, account creation date, and export timestamp; exclude provider secrets, authentication tokens, and operational logs.
- Provide delete controls per reminder and a separate account deletion flow. Account deletion requires re-authentication, stops future sync, deletes active cloud records and sync tokens, and signs the user out.
- Finish active-database deletion promptly and expire backup copies within the stated 30-day window. Show this timeline before the user confirms account deletion.
- Keep an auditable deletion job identifier and completion state without retaining deleted reminder contents. Report failure and allow retry; do not claim deletion completed while jobs are pending.
- Local reminders are not removed by account deletion unless the user separately chooses “delete local data too.” Explain that removing the app can also remove local-only data, subject to platform backup behavior.

## Release gates

Before implementing this design, confirm the sign-in methods, hosting region, applicable privacy terms, provider retention settings, backup expiry, account support/contact process, and whether any future product scope requires syncing data beyond reminders. Add migration, authorization, export, deletion, offline-conflict, and retention-expiry tests before enabling the feature for users.
