import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'remote_status_dto.dart';

class IptvApiException implements Exception {
  const IptvApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class IptvnatorApiClient {
  IptvnatorApiClient({
    required this.baseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 3),
  }) : _client = client ?? http.Client();

  final String baseUrl;
  final Duration timeout;
  final http.Client _client;

  static const _prefix = '/api/remote-control';

  Future<RemoteStatusDto> getStatus() async {
    final response =
        await _client.get(_uri('$_prefix/status')).timeout(timeout);
    _requireSuccess(response);
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException(
          'Remote status response must be a JSON object.');
    }
    return RemoteStatusDto.fromJson(decoded);
  }

  Future<void> channelUp() => _post('$_prefix/channel/up');

  Future<void> channelDown() => _post('$_prefix/channel/down');

  Future<void> selectChannelByNumber(int number) {
    if (number < 1) {
      throw ArgumentError.value(number, 'number', 'Must be at least 1.');
    }
    return _post(
      '$_prefix/channel/select-number',
      body: {'number': number},
    );
  }

  Future<void> volumeUp() => _post('$_prefix/volume/up');

  Future<void> volumeDown() => _post('$_prefix/volume/down');

  Future<void> toggleMute() => _post('$_prefix/volume/toggle-mute');

  void close() => _client.close();

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Future<void> _post(String path, {Map<String, Object>? body}) async {
    final response = await _client
        .post(
          _uri(path),
          headers: const {'content-type': 'application/json'},
          body: jsonEncode(body ?? const <String, Object>{}),
        )
        .timeout(timeout);
    _requireSuccess(response);
  }

  void _requireSuccess(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw IptvApiException(
        'IPTVnator returned HTTP ${response.statusCode}.',
        statusCode: response.statusCode,
      );
    }
  }
}
