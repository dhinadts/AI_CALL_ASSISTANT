// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_call_assistant/main.dart';
import 'package:ai_call_assistant/features/chat/application/chat_controller.dart';
import 'package:ai_call_assistant/features/chat/domain/chat_message.dart';
import 'package:ai_call_assistant/features/chat/domain/chat_repository.dart';
import 'package:ai_call_assistant/features/reminders/application/reminders_controller.dart';
import 'package:ai_call_assistant/features/reminders/data/drift_reminders_repository.dart';
import 'package:ai_call_assistant/features/reminders/data/reminders_database.dart';
import 'package:ai_call_assistant/features/reminders/domain/assistant_reminder.dart';
import 'package:ai_call_assistant/features/reminders/domain/reminder_proposal.dart';
import 'package:ai_call_assistant/features/reminders/domain/reminder_notification_service.dart';
import 'package:ai_call_assistant/features/reminders/domain/transcript_extraction_repository.dart';

void main() {
  testWidgets('user can add a reminder from the reminders tab', (tester) async {
    final database = RemindersDatabase(NativeDatabase.memory());
    final chatRepository = _FakeChatRepository();
    addTearDown(database.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          chatRepositoryProvider.overrideWithValue(chatRepository),
          remindersDatabaseProvider.overrideWith((ref) => database),
          reminderNotificationServiceProvider.overrideWith(
            (ref) => _FakeReminderNotificationService(),
          ),
        ],
        child: const DhinadtsApp(),
      ),
    );
    expect(find.text('DHINADTS'), findsOneWidget);

    await tester.tap(find.text('AI chat').last);
    await tester.pumpAndSettle();
    expect(find.text('AI conversation'), findsOneWidget);

    await tester.tap(find.text('தமிழ்'));
    await tester.enterText(find.byType(TextField), 'Hello assistant');
    await tester.tap(find.byTooltip('Send message'));
    await tester.pumpAndSettle();
    expect(find.text('Hello assistant'), findsOneWidget);
    expect(find.text('Chat test reply'), findsOneWidget);
    expect(chatRepository.lastLanguage, ChatLanguage.tamil);

    await tester.tap(find.text('Calls').last);
    await tester.pumpAndSettle();
    expect(find.text('Call management'), findsOneWidget);
    expect(
      find.textContaining('Call control is not connected'),
      findsOneWidget,
    );

    await tester.tap(find.text('Reminders').last);
    await tester.pumpAndSettle();
    expect(find.text('Smart reminders'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Review call notes');
    await tester.tap(find.byTooltip('Add reminder'));
    await tester.pumpAndSettle();

    expect(find.text('Review call notes'), findsOneWidget);

    await tester.tap(find.byTooltip('Edit reminder'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Updated call notes');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Updated call notes'), findsOneWidget);

    final saved = await DriftRemindersRepository(database).loadAll();
    expect(saved, hasLength(1));
    expect(saved.single.title, 'Updated call notes');
  });

  testWidgets('transcript drafts are edited and selected before saving', (
    tester,
  ) async {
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
        child: const DhinadtsApp(),
      ),
    );

    await tester.tap(find.text('Reminders').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Extract from text'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('transcript-input')),
      'Call Arun about the proposal and send notes to the team.',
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
  });
}

class _FakeReminderNotificationService implements ReminderNotificationService {
  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> schedule(AssistantReminder reminder) async {}

  @override
  Future<void> cancel(String reminderId) async {}
}

class _FakeChatRepository implements ChatRepository {
  ChatLanguage? lastLanguage;

  @override
  Future<String> replyTo({
    required List<ChatMessage> messages,
    required ChatLanguage language,
    required ChatCancellationToken cancellation,
  }) async {
    lastLanguage = language;
    return 'Chat test reply';
  }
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
