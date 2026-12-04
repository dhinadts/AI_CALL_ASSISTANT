import 'assistant_reminder.dart';

abstract interface class ReminderNotificationService {
  Future<bool> requestPermission();
  Future<void> schedule(AssistantReminder reminder);
  Future<void> cancel(String reminderId);
}
