import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:iptvnator_remote/features/remote/data/iptvnator_api_client.dart';
import 'package:iptvnator_remote/features/remote/data/remote_settings_store.dart';
import 'package:iptvnator_remote/features/remote/state/remote_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const statusBody = {
    'portal': 'xtream',
    'isLiveView': true,
    'channelName': 'News',
    'channelNumber': 4,
    'epgTitle': 'Current programme',
    'supportsVolume': false,
  };

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'pc_ip_address': '192.168.1.4',
      'pc_port_number': 8765,
    });
  });

  test('polling pauses in background and resumes in foreground without overlap',
      () async {
    var requests = 0;
    var activeRequests = 0;
    var maximumActiveRequests = 0;
    final controller = RemoteController(
      pollInterval: const Duration(milliseconds: 10),
      apiClientFactory: (baseUrl) => IptvnatorApiClient(
        baseUrl: baseUrl,
        client: MockClient((_) async {
          requests++;
          activeRequests++;
          if (activeRequests > maximumActiveRequests) {
            maximumActiveRequests = activeRequests;
          }
          await Future<void>.delayed(const Duration(milliseconds: 30));
          activeRequests--;
          return http.Response(jsonEncode(statusBody), 200);
        }),
      ),
    );
    addTearDown(controller.dispose);

    await controller.initialize();
    await controller.refreshStatus();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(controller.status?.portal, 'xtream');
    expect(maximumActiveRequests, 1);

    controller.setForeground(false);
    final backgroundRequestCount = requests;
    await Future<void>.delayed(const Duration(milliseconds: 70));
    expect(requests, backgroundRequestCount);

    controller.setForeground(true);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(requests, greaterThan(backgroundRequestCount));
  });

  test('retains the last good status but marks failed refresh disconnected',
      () async {
    var fail = false;
    final controller = RemoteController(
      pollInterval: const Duration(days: 1),
      apiClientFactory: (baseUrl) => IptvnatorApiClient(
        baseUrl: baseUrl,
        client: MockClient(
          (_) async => fail
              ? http.Response('Unavailable', 503)
              : http.Response(jsonEncode(statusBody), 200),
        ),
      ),
    );
    addTearDown(controller.dispose);

    await controller.initialize();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(controller.isConnected, isTrue);
    final lastUpdatedAt = controller.lastSuccessfulRefresh;

    fail = true;
    await controller.refreshStatus();

    expect(controller.status?.channelName, 'News');
    expect(controller.lastSuccessfulRefresh, lastUpdatedAt);
    expect(controller.isConnected, isFalse);
    expect(controller.footerText, contains('Disconnected'));
    expect(controller.errorMessage, contains('Remote Control is enabled'));
  });

  test('malformed status retains last good playback and reports stale state',
      () async {
    var malformed = false;
    final controller = RemoteController(
      pollingEnabled: false,
      apiClientFactory: (baseUrl) => IptvnatorApiClient(
        baseUrl: baseUrl,
        client: MockClient((_) async => malformed
            ? http.Response('{"portal":"m3u"}', 200)
            : http.Response(jsonEncode(statusBody), 200)),
      ),
    );
    addTearDown(controller.dispose);

    await controller.initialize();
    await controller.refreshStatus();
    expect(controller.isConnected, isTrue);
    malformed = true;
    await controller.refreshStatus();

    expect(controller.status?.channelName, 'News');
    expect(controller.isConnected, isFalse);
    expect(
        controller.errorMessage, contains('Check that IPTVnator is running'));
  });

  test('footer timestamp refreshes once per configured interval', () async {
    final controller = RemoteController(
      pollingEnabled: false,
      footerRefreshInterval: const Duration(milliseconds: 1200),
      apiClientFactory: (baseUrl) => IptvnatorApiClient(
        baseUrl: baseUrl,
        client: MockClient(
          (_) async => http.Response(jsonEncode(statusBody), 200),
        ),
      ),
    );
    addTearDown(controller.dispose);

    await controller.initialize();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    final displayedText = controller.footerText;

    await Future<void>.delayed(const Duration(milliseconds: 1050));
    await controller.refreshStatus();
    expect(controller.footerText, displayedText);

    await Future<void>.delayed(const Duration(milliseconds: 250));
    expect(controller.footerText, isNot(displayedText));
  });

  test('saving a new host restarts polling immediately against that host',
      () async {
    final requestHosts = <String>[];
    final controller = RemoteController(
      pollInterval: const Duration(days: 1),
      apiClientFactory: (baseUrl) => IptvnatorApiClient(
        baseUrl: baseUrl,
        client: MockClient((request) async {
          requestHosts.add(request.url.host);
          return http.Response(jsonEncode(statusBody), 200);
        }),
      ),
    );
    addTearDown(controller.dispose);

    await controller.initialize();
    await controller.refreshStatus();
    expect(requestHosts, contains('192.168.1.4'));

    await controller.saveSettings(
      const RemoteConnectionSettings(ipAddress: '192.168.1.5', port: 8765),
    );
    controller.startPolling();
    await controller.refreshStatus();

    expect(requestHosts, contains('192.168.1.5'));
  });

  test('channel command remains pending until status confirms the new channel',
      () async {
    var activePosition = 1;
    var upRequests = 0;
    final controller = RemoteController(
      pollInterval: const Duration(milliseconds: 5),
      confirmationTimeout: const Duration(milliseconds: 250),
      apiClientFactory: (baseUrl) => IptvnatorApiClient(
        baseUrl: baseUrl,
        client: MockClient((request) async {
          if (request.method == 'POST') {
            expect(request.url.path, '/api/remote-control/channel/up');
            upRequests++;
            return http.Response('{"success":true}', 200);
          }
          return http.Response(
            jsonEncode({...statusBody, 'channelNumber': activePosition}),
            200,
          );
        }),
      ),
    );
    addTearDown(controller.dispose);

    await controller.initialize();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    final command = controller.channelUp();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(controller.isBusy, isTrue);
    expect(controller.status?.channelNumber, 1);
    expect(controller.actionMessage, isNull);

    activePosition = 2;
    await command;

    expect(upRequests, 1);
    expect(controller.status?.channelNumber, 2);
    expect(controller.currentChannel?.position, 2);
    expect(controller.previousChannel?.position, 1);
    expect(controller.isBusy, isFalse);
    expect(controller.actionMessage, isNull);
  });

  test('does not send volume commands when the status reports unsupported',
      () async {
    var postCount = 0;
    final controller = RemoteController(
      pollInterval: const Duration(days: 1),
      apiClientFactory: (baseUrl) => IptvnatorApiClient(
        baseUrl: baseUrl,
        client: MockClient((request) async {
          if (request.method == 'POST') postCount++;
          return http.Response(
            jsonEncode({...statusBody, 'supportsVolume': false}),
            200,
          );
        }),
      ),
    );
    addTearDown(controller.dispose);

    await controller.initialize();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    await controller.volumeUp();
    await controller.volumeDown();
    await controller.toggleMute();

    expect(controller.supportsVolume, isFalse);
    expect(postCount, 0);
  });

  test('numeric buffer enforces four digits and DEL and CLR semantics',
      () async {
    final controller = RemoteController(pollingEnabled: false);
    addTearDown(controller.dispose);
    await controller.initialize();

    expect(controller.numericInput, isEmpty);
    expect(controller.canSubmitNumber, isFalse);
    controller.deleteDigit();
    controller.appendDigit('0');
    controller.appendDigit('0');
    controller.appendDigit('3');
    controller.appendDigit('1');
    controller.appendDigit('9');

    expect(controller.numericInput, '0031');
    expect(controller.canSubmitNumber, isTrue);
    controller.deleteDigit();
    expect(controller.numericInput, '003');
    controller.clearDigits();
    expect(controller.numericInput, isEmpty);
    expect(controller.canSubmitNumber, isFalse);
  });

  test('numeric selection sends integer and clears only after status confirms',
      () async {
    var activePosition = 1;
    var selectionBody = <String, dynamic>{};
    final controller = RemoteController(
      pollingEnabled: false,
      pollInterval: const Duration(milliseconds: 5),
      confirmationTimeout: const Duration(milliseconds: 250),
      apiClientFactory: (baseUrl) => IptvnatorApiClient(
        baseUrl: baseUrl,
        client: MockClient((request) async {
          if (request.method == 'POST') {
            selectionBody = jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response('{"success":true}', 200);
          }
          return http.Response(
            jsonEncode({
              ...statusBody,
              'portal': 'm3u',
              'channelNumber': activePosition,
            }),
            200,
          );
        }),
      ),
    );
    addTearDown(controller.dispose);

    await controller.initialize();
    await controller.refreshStatus();
    controller.appendDigit('0');
    controller.appendDigit('0');
    controller.appendDigit('3');

    final command = controller.submitChannelNumber();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(selectionBody, {'number': 3});
    expect(controller.numericInput, '003');
    expect(controller.isBusy, isTrue);

    activePosition = 3;
    await command;

    expect(controller.numericInput, isEmpty);
    expect(controller.status?.channelNumber, 3);
    expect(controller.currentChannel?.position, 3);
    expect(controller.previousChannel?.position, 1);
    expect(controller.actionMessage, isNull);
  });

  test('selecting the current channel does not duplicate recall history',
      () async {
    var activePosition = 1;
    var activeName = 'Channel 1';
    final controller = RemoteController(
      pollingEnabled: false,
      apiClientFactory: (baseUrl) => IptvnatorApiClient(
        baseUrl: baseUrl,
        client: MockClient((request) async {
          if (request.method == 'POST') {
            return http.Response('{"success":true}', 200);
          }
          return http.Response(
            jsonEncode({
              ...statusBody,
              'portal': 'm3u',
              'channelNumber': activePosition,
              'channelName': activeName,
            }),
            200,
          );
        }),
      ),
    );
    addTearDown(controller.dispose);

    await controller.initialize();
    await controller.refreshStatus();
    activePosition = 2;
    activeName = 'Channel 2';
    await controller.refreshStatus();

    activeName = 'Channel 2 - Updated';
    controller.appendDigit('2');
    await controller.submitChannelNumber();

    expect(controller.currentChannel?.position, 2);
    expect(controller.previousChannel?.position, 1);
  });

  test('failed numeric selection retains the entered number', () async {
    final controller = RemoteController(
      pollingEnabled: false,
      apiClientFactory: (baseUrl) => IptvnatorApiClient(
        baseUrl: baseUrl,
        client: MockClient((request) async {
          if (request.method == 'POST') {
            return http.Response('Unavailable', 503);
          }
          return http.Response(jsonEncode(statusBody), 200);
        }),
      ),
    );
    addTearDown(controller.dispose);

    await controller.initialize();
    await controller.refreshStatus();
    controller.appendDigit('4');
    await controller.submitChannelNumber();

    expect(controller.numericInput, '4');
    expect(controller.actionMessage, contains('HTTP 503'));
  });

  test('recall toggles channel positions only after status confirmation',
      () async {
    var activePosition = 1;
    final requestedPositions = <int>[];
    final controller = RemoteController(
      pollingEnabled: false,
      pollInterval: const Duration(milliseconds: 5),
      confirmationTimeout: const Duration(milliseconds: 250),
      apiClientFactory: (baseUrl) => IptvnatorApiClient(
        baseUrl: baseUrl,
        client: MockClient((request) async {
          if (request.method == 'POST') {
            requestedPositions.add(
              (jsonDecode(request.body) as Map<String, dynamic>)['number']
                  as int,
            );
            return http.Response('{"success":true}', 200);
          }
          return http.Response(
            jsonEncode({
              ...statusBody,
              'portal': 'm3u',
              'channelNumber': activePosition,
              'channelName': 'Channel $activePosition',
            }),
            200,
          );
        }),
      ),
    );
    addTearDown(controller.dispose);

    await controller.initialize();
    await controller.refreshStatus();
    expect(controller.canRecall, isFalse);

    activePosition = 2;
    await controller.refreshStatus();
    expect(controller.previousChannel?.position, 1);
    expect(controller.currentChannel?.position, 2);

    final firstRecall = controller.recall();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(controller.currentChannel?.position, 2);
    expect(controller.previousChannel?.position, 1);
    activePosition = 1;
    await firstRecall;
    expect(controller.currentChannel?.position, 1);
    expect(controller.previousChannel?.position, 2);

    final secondRecall = controller.recall();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    activePosition = 2;
    await secondRecall;
    expect(requestedPositions, [1, 2]);
    expect(controller.currentChannel?.position, 2);
    expect(controller.previousChannel?.position, 1);
  });

  test('failed recall preserves the current and previous snapshots', () async {
    var activePosition = 1;
    final controller = RemoteController(
      pollingEnabled: false,
      apiClientFactory: (baseUrl) => IptvnatorApiClient(
        baseUrl: baseUrl,
        client: MockClient((request) async {
          if (request.method == 'POST') {
            return http.Response('Unavailable', 503);
          }
          return http.Response(
            jsonEncode({
              ...statusBody,
              'portal': 'm3u',
              'channelNumber': activePosition,
              'channelName': 'Channel $activePosition',
            }),
            200,
          );
        }),
      ),
    );
    addTearDown(controller.dispose);

    await controller.initialize();
    await controller.refreshStatus();
    activePosition = 2;
    await controller.refreshStatus();
    await controller.recall();

    expect(controller.currentChannel?.position, 2);
    expect(controller.previousChannel?.position, 1);
    expect(controller.actionMessage, contains('HTTP 503'));
  });
}
