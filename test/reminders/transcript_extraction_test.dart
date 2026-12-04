import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:ai_call_assistant/features/reminders/application/reminders_controller.dart';
import 'package:ai_call_assistant/features/reminders/data/drift_reminders_repository.dart';
import 'package:ai_call_assistant/features/reminders/data/http_transcript_extraction_repository.dart';
import 'package:ai_call_assistant/features/reminders/data/reminders_database.dart';
import 'package:ai_call_assistant/features/reminders/domain/assistant_reminder.dart';
import 'package:ai_call_assistant/features/reminders/domain/reminder_proposal.dart';
import 'package:ai_call_assistant/features/reminders/domain/reminder_notification_service.dart';
import 'package:ai_call_assistant/features/reminders/domain/transcript_extraction_repository.dart';
import 'package:ai_call_assistant/features/reminders/presentation/reminders_screen.dart';

void main() {
  test(
    'sends text, language, and device timezone to the extraction endpoint',
    () async {
      late http.Request capturedRequest;
      final client = MockClient((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode({
            'proposals': [
              {'title': 'Call Arun', 'dueAt': '2026-12-05T03:30:00.000Z'},
            ],
          }),
          200,
        );
      });
      addTearDown(client.close);
      final repository = HttpTranscriptExtractionRepository(
        client: client,
        baseUri: Uri.parse('https://chat.example.test/api/'),
        timeZoneLookup: () async => 'Asia/Kolkata',
      );

      final timeZone = await repository.getDeviceTimeZone();
      final proposals = await repository.extract(
        text: 'Call Arun on December 5 at 9am.',
        language: 'en',
        timeZone: timeZone,
      );

      expect(capturedRequest.url.path, '/api/reminders/extract');
      expect(jsonDecode(capturedRequest.body), {
        'text': 'Call Arun on December 5 at 9am.',
        'language': 'en',
        'timeZone': 'Asia/Kolkata',
      });
      expect(proposals.single.title, 'Call Arun');
      expect(proposals.single.dueAt, isNotNull);
    },
  );

  testWidgets(
    'extracted proposals are not saved before review and confirmation',
    (tester) async {
      final database = RemindersDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            remindersDatabaseProvider.overrideWith((ref) => database),
            reminderNotificationServiceProvider.overrideWith(
              (ref) => _FakeReminderNotificationService(),
            ),
            transcriptExtractionRepositoryProvider.overrideWith(
              (ref) => _FakeTranscriptExtractionRepository(),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(body: SafeArea(child: RemindersScreen())),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Extract from text'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('transcript-input')),
        'Call Arun and send notes.',
      );
      await tester.tap(find.text('Find reminders'));
      await tester.pumpAndSettle();

      expect(await DriftRemindersRepository(database).loadAll(), isEmpty);
      expect(find.text('Save selected (2)'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('proposal-title-0')),
        'Call Arun back',
      );
      await tester.tap(find.byType(Checkbox).last);
      await tester.pumpAndSettle();
      expect(find.text('Save selected (1)'), findsOneWidget);
      await tester.tap(find.text('Save selected (1)'));
      await tester.pumpAndSettle();

      final saved = await DriftRemindersRepository(database).loadAll();
      expect(saved, hasLength(1));
      expect(saved.single.title, 'Call Arun back');
    },
  );
}

class _FakeTranscriptExtractionRepository
    implements TranscriptExtractionRepository {
  @override
  Future<String> getDeviceTimeZone() async => 'Asia/Kolkata';

  @override
  Future<List<ReminderProposal>> extract({
    required String text,
    required String language,
    required String timeZone,
  }) async => [
    const ReminderProposal(title: 'Call Arun'),
    const ReminderProposal(title: 'Send notes'),
  ];
}

class _FakeReminderNotificationService implements ReminderNotificationService {
  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> schedule(AssistantReminder reminder) async {}

  @override
  Future<void> cancel(String reminderId) async {}
}
