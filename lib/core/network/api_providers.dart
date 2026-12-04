import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

final apiBaseUriProvider = Provider<Uri>(
  (ref) => Uri.parse(
    const String.fromEnvironment(
      'CHAT_API_BASE_URL',
      defaultValue: 'http://10.0.2.2:3000/api/',
    ),
  ),
);

final apiHttpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});
