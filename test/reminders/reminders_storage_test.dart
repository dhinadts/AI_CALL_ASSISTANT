import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ai_call_assistant/features/reminders/application/reminders_controller.dart';
import 'package:ai_call_assistant/features/reminders/data/drift_reminders_repository.dart';
import 'package:ai_call_assistant/features/reminders/data/reminders_database.dart';
import 'package:ai_call_assistant/features/reminders/domain/assistant_reminder.dart';
import 'package:ai_call_assistant/features/reminders/domain/reminder_notification_service.dart';

void main() {
  test('reminder due dates and edits survive repository reloads', () async {
    final database = RemindersDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final repository = DriftRemindersRepository(database);
    final dueAt = DateTime(2026, 12, 4, 10, 30);

    await repository.save(
      AssistantReminder(
        id: 'reminder-1',
        title: 'Call the client',
        dueAt: dueAt,
      ),
    );

    final reloaded = DriftRemindersRepository(database);
    final saved = await reloaded.loadAll();
    expect(saved.single.title, 'Call the client');
    expect(saved.single.dueAt, dueAt);

    await repository.save(
      saved.single.copyWith(
        title: 'Call the client back',
        dueAt: dueAt.add(const Duration(hours: 1)),
      ),
    );
    final edited = (await reloaded.loadAll()).single;
    expect(edited.title, 'Call the client back');
    expect(edited.dueAt, dueAt.add(const Duration(hours: 1)));

    await repository.delete(edited.id);
    expect(await reloaded.loadAll(), isEmpty);
  });

  test(
    'a denied notification permission does not discard the reminder',
    () async {
      final database = RemindersDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final notifications = _DeniedNotificationService();
      final container = ProviderContainer.test(
        overrides: [
          remindersDatabaseProvider.overrideWith((ref) => database),
          reminderNotificationServiceProvider.overrideWith(
            (ref) => notifications,
          ),
        ],
      );

      await container.read(remindersProvider.future);
      final notificationEnabled = await container
          .read(remindersProvider.notifier)
          .add('Review the call summary', dueAt: DateTime(2026, 12, 5, 9));

      expect(notificationEnabled, isFalse);
      expect(notifications.requestCount, 1);
      expect(notifications.scheduled, isEmpty);
      final saved = await DriftRemindersRepository(database).loadAll();
      expect(saved.single.title, 'Review the call summary');
      expect(saved.single.dueAt, DateTime(2026, 12, 5, 9));
    },
  );
}

class _DeniedNotificationService implements ReminderNotificationService {
  int requestCount = 0;
  final List<AssistantReminder> scheduled = [];

  @override
  Future<bool> requestPermission() async {
    requestCount++;
    return false;
  }

  @override
  Future<void> schedule(AssistantReminder reminder) async {
    scheduled.add(reminder);
  }

  @override
  Future<void> cancel(String reminderId) async {}
}
