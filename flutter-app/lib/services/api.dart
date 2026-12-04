import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/models.dart';

class NammaApi {
  NammaApi(this.url, this.token);
  String url, token;
  Map<String, String> get _headers => {
    'X-Namma-Token': token,
    'Content-Type': 'application/json',
  };
  Uri _uri(String path) =>
      Uri.parse('${url.replaceFirst(RegExp(r'/$'), '')}/$path');
  Future<bool> health() async {
    try {
      return (await http
                  .get(_uri('health'), headers: {'X-Namma-Token': token})
                  .timeout(const Duration(seconds: 4)))
              .statusCode ==
          200;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>> intent(String text) async =>
      _post('api/v1/intent', {'transcript': text});
  Future<String> startSession(String workflow, String transcript) async =>
      (await _post('api/v1/session/start', {
            'workflow': workflow,
            'transcript': transcript,
          }))['session_id']
          as String;
  Future<Map<String, dynamic>> guidance(
    String session,
    ScreenSnapshot snapshot,
  ) async => _post('api/v1/guidance', {
    'session_id': session,
    'snapshot': snapshot.toJson(),
  });
  Future<String> transcribe(File audio) async {
    final request = http.MultipartRequest('POST', _uri('api/v1/transcribe'))
      ..headers['X-Namma-Token'] = token
      ..files.add(await http.MultipartFile.fromPath('audio', audio.path));
    final response = await http.Response.fromStream(
      await request.send().timeout(const Duration(seconds: 35)),
    );
    if (response.statusCode >= 300) throw HttpException('Transcription failed');
    return (jsonDecode(response.body) as Map<String, dynamic>)['transcript']
        as String;
  }

  Future<Map<String, dynamic>> _post(String path, Object body) async {
    final response = await http
        .post(_uri(path), headers: _headers, body: jsonEncode(body))
        .timeout(const Duration(seconds: 25));
    if (response.statusCode >= 300) {
      throw HttpException('Server error ${response.statusCode}');
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }
}
