import 'dart:convert';

import 'package:http/http.dart' as http;

const kUserAgent = 'Mozilla/5.0 (Linux; Android) Tindex/1.0';

class FetchException implements Exception {
  const FetchException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// GET [url] and return the body as text. Non-200 answers and slow servers
/// become a [FetchException] with a short reason.
Future<String> getText(http.Client client, String url, {Duration timeout = const Duration(seconds: 12)}) async {
  final http.Response res;
  try {
    res = await client
        .get(
          Uri.parse(url),
          headers: {
            'User-Agent': kUserAgent,
            'Accept': 'application/rss+xml, application/xml, application/json, text/xml, */*',
          },
        )
        .timeout(timeout);
  } on http.ClientException catch (e) {
    throw FetchException('Could not connect (${e.message})');
  } on Exception catch (e) {
    throw FetchException(e.toString().contains('Timeout') ? 'Timed out' : 'Could not connect');
  }
  if (res.statusCode != 200) throw FetchException('HTTP ${res.statusCode}');
  // Decode as UTF-8 ourselves: some feeds send no charset and the default would be Latin-1.
  return utf8.decode(res.bodyBytes, allowMalformed: true);
}
