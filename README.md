# DHINADTS AI Call Assistant

Flutter application foundation for an assistant focused on conversations, follow-ups, and Android call management.

## Current milestone

The Flutter app uses GoRouter for the four main destinations and Riverpod for feature state. Screens and feature contracts are split by domain under `lib/features/`.

- AI chat sends bilingual text to the NestJS API; provider credentials are server-only. The server env example uses OpenRouter's free-model router as a starter, but requires a key you create in your provider account and remains subject to provider limits.
- Reminders are stored locally with Drift, including editable due dates. Users can paste text, review/edit/select extracted reminder drafts, and explicitly save them. The text is sent to the backend for extraction and is not stored there. Local notifications are scheduled when permission is granted; denial keeps the reminder and displays an explanation.
- Chat has user-triggered Tamil/English speech-to-text and on-demand text-to-speech behind replaceable adapters. Dictation fills the composer; no speech is sent until the user chooses to send it.
- Android includes an early `ROLE_DIALER`/`InCallService` spike with manual answer/end controls behind a platform interface. It is not a complete default dialer: there is no dial pad, full incoming/ongoing call UI, physical-device verification, auto-answer, or call recording.
- Cellular call recording and call-audio transcription are not implemented. Accessibility APIs are not used to capture call audio.
- The chat API is not authenticated. Do not expose the development server publicly; production needs an authenticated gateway and HTTPS.
- Accounts and cloud sync are not implemented. The proposed auth, retention, export/deletion, and reminder-only sync rules are documented in [docs/accounts-cloud-sync-spec.md](docs/accounts-cloud-sync-spec.md) and need product/deployment review before implementation.

## Run and verify

```sh
flutter pub get
dart run build_runner build
flutter run
flutter test
flutter analyze
```

Run the API from `server/` using the commands in [server/README.md](server/README.md). For Android Emulator, the Flutter default API URL is `http://10.0.2.2:3000/api/`; use `--dart-define=CHAT_API_BASE_URL=...` to override it.

## Target architecture

Keep Flutter responsible for presentation and product workflows, and isolate platform or network access behind feature interfaces.

| Area | Target responsibility | Current state |
| --- | --- | --- |
| Flutter app | Feature-first UI, navigation, state, domain rules | GoRouter, Riverpod, feature screens and controllers |
| Android | Local notifications and eligible-device call control | Notification scheduling plus an early default-dialer/InCallService spike; not a complete dialer |
| AI gateway | Provider-neutral chat and extraction APIs | OpenAI-compatible chat and text extraction adapters |
| Backend | NestJS API, authentication, provider credentials | Chat endpoint and server-side provider configuration; authentication is not implemented |
| Storage | Drift local data; optional PostgreSQL/Supabase sync | Drift reminder database; cloud sync not implemented |

`ChatRepository`, `RemindersRepository`, `TranscriptExtractionRepository`, `CallStatusRepository`, `SpeechRecognitionAdapter`, and `TextToSpeechAdapter` isolate features behind replaceable adapters. The chat client supports loading, retry, cancellation, and Auto/English/Tamil selection. Extracted reminders remain editable drafts until explicitly saved. No call recording or transcription is included.

## Delivery phases

1. **Flutter foundation:** Establish feature-first presentation/domain/data boundaries, app theme, navigation, Riverpod state, and unit/widget tests. Keep service interfaces injectable. Acceptance: app builds on Android and iOS; navigation and reminder use cases are tested without a network.
2. **Android call management:** An early Kotlin platform boundary and `InCallService` role request are present. Before any release, implement a complete dial pad and incoming/ongoing call UI and verify on supported physical devices. Acceptance: role denial and unsupported devices remain usable; no unrelated call-log permission is requested.
3. **Auto-answer policy:** Add opt-in settings only after manual call control works. Treat five rings as a configurable approximation, not a guaranteed timer; carrier and device behavior varies. Acceptance: user can disable it, and call behavior is tested on supported physical devices.
4. **AI chat:** A provider-neutral HTTP contract, NestJS endpoint, and OpenAI-compatible adapter are implemented. The server example targets OpenRouter's free router. Keep all provider keys on the server. Before release, add authentication and production HTTPS. Acceptance: loading, error, cancellation, retry, and Tamil/English input are covered; secrets are absent from the app bundle.
5. **Bilingual voice:** User-triggered speech recognition fills the chat composer and native TTS can read assistant replies. Both are behind adapters. Acceptance: language switching and permission/device failure leave text chat available.
6. **Authorized recordings:** Not implemented. Any future recording must be separately opt-in and reviewed for device support, clear consent, applicable law, and app-store policy. Do not use Accessibility APIs to capture call audio.
7. **Smart reminders:** Local persistence, due-date editing, notifications, and text-to-reminder proposal review are implemented. The user must edit/select and save proposals. Audio transcription remains a separate future feature.
8. **Backend and sync:** Local workflows are in place; the recommended account and sync rules are drafted in `docs/accounts-cloud-sync-spec.md`. Implement authentication, encrypted transport, retention controls, and opt-in reminder sync only after the spec's release gates are reviewed. Acceptance: account deletion and data export/retention behavior are implemented and tested.

## Android constraints

`CallScreeningService` screens calls; it is not the API for answering them. A default phone app built around Telecom APIs is the relevant direction for call control and has role, lifecycle, policy, and device requirements. Neither Flutter nor a five-ring counter can guarantee answering every incoming cellular call. Call audio recording is separately restricted on many devices and Android versions.

Do not commit API keys, signing secrets, or user call data. Review current Android and Google Play requirements before adding sensitive permissions or publishing.
