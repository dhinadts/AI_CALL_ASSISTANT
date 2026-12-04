import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_providers.dart';
import '../data/drift_reminders_repository.dart';
import '../data/http_transcript_extraction_repository.dart';
import '../data/local_reminder_notification_service.dart';
import '../domain/assistant_reminder.dart';
import '../data/reminders_database.dart';
import '../domain/reminder_proposal.dart';
import '../domain/reminder_notification_service.dart';
import '../domain/reminders_repository.dart';
import '../domain/transcript_extraction_repository.dart';

final remindersDatabaseProvider = Provider<RemindersDatabase>((ref) {
  final database = RemindersDatabase.open();
  ref.onDispose(database.close);
  return database;
});

final remindersRepositoryProvider = Provider<RemindersRepository>(
  (ref) => DriftRemindersRepository(ref.watch(remindersDatabaseProvider)),
);

final reminderNotificationServiceProvider =
    Provider<ReminderNotificationService>(
      (ref) => LocalReminderNotificationService(),
    );

final transcriptExtractionRepositoryProvider =
    Provider<TranscriptExtractionRepository>(
      (ref) => HttpTranscriptExtractionRepository(
        client: ref.watch(apiHttpClientProvider),
        baseUri: ref.watch(apiBaseUriProvider),
      ),
    );

final remindersProvider =
    AsyncNotifierProvider<RemindersController, List<AssistantReminder>>(
      RemindersController.new,
    );

class RemindersController extends AsyncNotifier<List<AssistantReminder>> {
  @override
  Future<List<AssistantReminder>> build() =>
      ref.watch(remindersRepositoryProvider).loadAll();

  Future<bool> add(String title, {DateTime? dueAt}) async {
    final reminder = AssistantReminder(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: title,
      dueAt: dueAt,
    );
    await _save(reminder);
    if (dueAt == null) return true;
    return _syncNotification(reminder);
  }

  Future<bool> editReminder(AssistantReminder reminder) async {
    await _save(reminder);
    return _syncNotification(reminder);
  }

  Future<bool> addProposals(List<ReminderProposal> proposals) async {
    final now = DateTime.now().microsecondsSinceEpoch;
    final reminders = proposals
        .where((proposal) => proposal.title.trim().isNotEmpty)
        .toList(growable: false)
        .asMap()
        .entries
        .map(
          (entry) => AssistantReminder(
            id: '$now-${entry.key}',
            title: entry.value.title.trim(),
            dueAt: entry.value.dueAt,
          ),
        )
        .toList(growable: false);
    if (reminders.isEmpty) return true;

    final repository = ref.read(remindersRepositoryProvider);
    for (final reminder in reminders) {
      await repository.save(reminder);
    }
    state = AsyncData(await repository.loadAll());

    final scheduledReminders = reminders
        .where(
          (reminder) =>
              reminder.dueAt != null && reminder.dueAt!.isAfter(DateTime.now()),
        )
        .toList(growable: false);
    if (scheduledReminders.isEmpty) return true;

    final notifications = ref.read(reminderNotificationServiceProvider);
    try {
      if (!await notifications.requestPermission()) return false;
      for (final reminder in scheduledReminders) {
        await notifications.schedule(reminder);
      }
      return true;
    } on Exception {
      return false;
    }
  }

  Future<bool> toggle(AssistantReminder reminder) =>
      editReminder(reminder.copyWith(done: !reminder.done));

  Future<void> delete(String id) async {
    await ref.read(remindersRepositoryProvider).delete(id);
    state = AsyncData(await ref.read(remindersRepositoryProvider).loadAll());
    try {
      await ref.read(reminderNotificationServiceProvider).cancel(id);
    } on Exception {
      // The persisted reminder remains deleted if the OS cannot cancel an alert.
    }
  }

  Future<void> _save(AssistantReminder reminder) async {
    await ref.read(remindersRepositoryProvider).save(reminder);
    state = AsyncData(await ref.read(remindersRepositoryProvider).loadAll());
  }

  Future<bool> _syncNotification(AssistantReminder reminder) async {
    final notifications = ref.read(reminderNotificationServiceProvider);
    final dueAt = reminder.dueAt;
    if (dueAt == null || reminder.done || !dueAt.isAfter(DateTime.now())) {
      try {
        await notifications.cancel(reminder.id);
      } on Exception {
        return false;
      }
      return true;
    }

    try {
      if (!await notifications.requestPermission()) return false;
      await notifications.schedule(reminder);
      return true;
    } on Exception {
      return false;
    }
  }
}
