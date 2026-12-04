import 'reminder_proposal.dart';

abstract interface class TranscriptExtractionRepository {
  Future<String> getDeviceTimeZone();

  Future<List<ReminderProposal>> extract({
    required String text,
    required String language,
    required String timeZone,
  });
}
