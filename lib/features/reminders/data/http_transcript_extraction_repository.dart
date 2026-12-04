import 'dart:convert';

import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:http/http.dart' as http;

import '../domain/reminder_proposal.dart';
import '../domain/transcript_extraction_repository.dart';

class HttpTranscriptExtractionRepository
    implements TranscriptExtractionRepository {
  const HttpTranscriptExtractionRepository({
    required this.client,
    required this.baseUri,
    this.timeZoneLookup = _deviceTimeZone,
  });

  final http.Client client;
  final Uri baseUri;
  final Future<String> Function() timeZoneLookup;

  @override
  Future<List<ReminderProposal>> extract({
    required String text,
    required String language,
    required String timeZone,
  }) async {
    final request = http.Request('POST', baseUri.resolve('reminders/extract'))
      ..headers['content-type'] = 'application/json'
      ..body = jsonEncode({
        'text': text,
        'language': language,
        'timeZone': timeZone,
      });
    final response = await http.Response.fromStream(await client.send(request));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw TranscriptExtractionException(
        response.statusCode == 503
            ? 'The AI service is unavailable. Try again later.'
            : 'Could not extract reminders (${response.statusCode}).',
      );
    }

    final payload = jsonDecode(response.body);
    if (payload is! Map<String, dynamic> || payload['proposals'] is! List) {
      throw const TranscriptExtractionException(
        'The extraction service returned an invalid response.',
      );
    }

    return (payload['proposals'] as List)
        .whereType<Map<String, dynamic>>()
        .map((item) {
          final title = item['title'];
          final dueAt = item['dueAt'];
          if (title is! String || title.trim().isEmpty) return null;
          return ReminderProposal(
            title: title.trim(),
            dueAt: dueAt is String ? DateTime.tryParse(dueAt)?.toLocal() : null,
          );
        })
        .whereType<ReminderProposal>()
        .toList(growable: false);
  }

  @override
  Future<String> getDeviceTimeZone() async {
    try {
      return await timeZoneLookup();
    } on Exception {
      return 'UTC';
    }
  }

  static Future<String> _deviceTimeZone() async =>
      (await FlutterTimezone.getLocalTimezone()).identifier;
}

class TranscriptExtractionException implements Exception {
  const TranscriptExtractionException(this.message);

  final String message;

  @override
  String toString() => message;
}
