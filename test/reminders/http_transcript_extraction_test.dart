import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:ai_call_assistant/features/reminders/data/http_transcript_extraction_repository.dart';

void main() {
  test(
    'sends user text and timezone, then parses proposed reminders',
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
      expect(
        proposals.single.dueAt,
        DateTime.parse('2026-12-05T03:30:00Z').toLocal(),
      );
    },
  );

  test('maps extraction service failures into readable errors', () async {
    final client = MockClient((_) async => http.Response('unavailable', 503));
    addTearDown(client.close);
    final repository = HttpTranscriptExtractionRepository(
      client: client,
      baseUri: Uri.parse('https://chat.example.test/api/'),
      timeZoneLookup: () async => 'UTC',
    );

    await expectLater(
      repository.extract(
        text: 'Send the notes',
        language: 'auto',
        timeZone: 'UTC',
      ),
      throwsA(
        isA<TranscriptExtractionException>().having(
          (error) => error.message,
          'message',
          contains('unavailable'),
        ),
      ),
    );
  });
}
