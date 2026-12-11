import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:iptvnator_remote/features/remote/data/iptvnator_api_client.dart';

void main() {
  const baseUrl = 'http://192.168.1.4:8765';
  const validStatus = {
    'portal': 'm3u',
    'isLiveView': true,
    'channelName': 'News',
    'channelNumber': 3,
    'supportsVolume': true,
    'volume': 0.5,
    'muted': false,
  };

  test('GET status uses exact endpoint and parses actual status fields',
      () async {
    final client = IptvnatorApiClient(
      baseUrl: baseUrl,
      client: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.toString(), '$baseUrl/api/remote-control/status');
        return http.Response(jsonEncode(validStatus), 200);
      }),
    );

    final status = await client.getStatus();

    expect(status.channelName, 'News');
    expect(status.channelNumber, 3);
    expect(status.supportsVolume, isTrue);
    client.close();
  });

  test('POST commands use verified paths and JSON number payload', () async {
    final requests = <http.Request>[];
    final client = IptvnatorApiClient(
      baseUrl: baseUrl,
      client: MockClient((request) async {
        requests.add(request);
        return http.Response('{"success":true}', 200);
      }),
    );

    await client.channelUp();
    await client.channelDown();
    await client.selectChannelByNumber(3);
    await client.volumeUp();
    await client.volumeDown();
    await client.toggleMute();

    expect(
      requests.map((request) => request.url.path).toList(),
      [
        '/api/remote-control/channel/up',
        '/api/remote-control/channel/down',
        '/api/remote-control/channel/select-number',
        '/api/remote-control/volume/up',
        '/api/remote-control/volume/down',
        '/api/remote-control/volume/toggle-mute',
      ],
    );
    expect(requests[0].headers['content-type'], 'application/json');
    expect(requests[0].body, '{}');
    expect(jsonDecode(requests[2].body), {'number': 3});
    expect(requests[3].body, '{}');
    client.close();
  });

  test('rejects malformed status and non-success HTTP responses', () async {
    final malformed = IptvnatorApiClient(
      baseUrl: baseUrl,
      client: MockClient(
        (_) async => http.Response('{"portal":"m3u"}', 200),
      ),
    );
    await expectLater(malformed.getStatus(), throwsFormatException);
    malformed.close();

    final unavailable = IptvnatorApiClient(
      baseUrl: baseUrl,
      client: MockClient((_) async => http.Response('Not Found', 404)),
    );
    await expectLater(
      unavailable.getStatus(),
      throwsA(
        isA<IptvApiException>().having(
          (error) => error.statusCode,
          'statusCode',
          404,
        ),
      ),
    );
    unavailable.close();
  });

  test('honors request timeouts', () async {
    final client = IptvnatorApiClient(
      baseUrl: baseUrl,
      timeout: const Duration(milliseconds: 10),
      client: MockClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        return http.Response(jsonEncode(validStatus), 200);
      }),
    );

    await expectLater(client.getStatus(), throwsA(isA<TimeoutException>()));
    client.close();
  });
}
