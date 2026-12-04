import '../domain/assistant_reminder.dart';
import '../domain/reminders_repository.dart';
import 'reminders_database.dart';

class DriftRemindersRepository implements RemindersRepository {
  const DriftRemindersRepository(this._database);

  final RemindersDatabase _database;

  @override
  Future<List<AssistantReminder>> loadAll() async =>
      (await _database.loadReminderRows())
          .map(
            (row) => AssistantReminder(
              id: row.id,
              title: row.title,
              dueAt: row.dueAt,
              done: row.done,
            ),
          )
          .toList(growable: false);

  @override
  Future<void> save(AssistantReminder reminder) =>
      _database.saveReminder(reminder);

  @override
  Future<void> delete(String id) => _database.deleteReminder(id);
}
