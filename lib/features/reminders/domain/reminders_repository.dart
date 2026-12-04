import 'assistant_reminder.dart';

abstract interface class RemindersRepository {
  Future<List<AssistantReminder>> loadAll();
  Future<void> save(AssistantReminder reminder);
  Future<void> delete(String id);
}
