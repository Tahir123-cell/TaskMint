import 'dart:convert';
import 'dart:io';

const bool isOnlineAiTransportSupported = true;

Future<String> postWorkerJson({
  required String url,
  required Map<String, dynamic> body,
}) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  try {
    final request = await client
        .postUrl(Uri.parse(url))
        .timeout(const Duration(seconds: 25));

    request.headers.contentType = ContentType.json;
    request.headers.set('X-TaskMint-App', 'TaskMint-v2');

    final bytes = utf8.encode(jsonEncode(body));
    request.add(bytes);

    final response = await request.close().timeout(const Duration(seconds: 25));
    final responseBody = await utf8.decoder.bind(response).join();

    if (response.statusCode == 200) {
      return responseBody;
    }

    String detail = 'HTTP ${response.statusCode}';
    try {
      final decoded = jsonDecode(responseBody);
      if (decoded is Map<String, dynamic> && decoded['error'] is String) {
        detail = decoded['error'] as String;
      }
    } catch (_) {}

    if (response.statusCode == 429) {
      throw const FormatException('Online AI is busy right now.');
    }
    throw FormatException('Online AI unavailable ($detail).');
  } finally {
    client.close(force: true);
  }
}