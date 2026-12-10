const bool isOnlineAiTransportSupported = false;

Future<String> postWorkerJson({
  required String url,
  required Map<String, dynamic> body,
}) async {
  throw UnsupportedError('Online AI is not supported in browser preview.');
}