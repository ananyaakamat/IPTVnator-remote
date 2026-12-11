import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:iptvnator_remote/features/remote/data/iptvnator_api_client.dart';
import 'package:iptvnator_remote/features/remote/state/remote_controller.dart';
import 'package:iptvnator_remote/features/remote/presentation/remote_screen.dart';
import 'package:iptvnator_remote/features/remote/presentation/widgets/remote_panel.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _remoteApp({
  bool supportsVolume = true,
  Duration pollInterval = const Duration(days: 1),
}) =>
    ChangeNotifierProvider(
      create: (_) => RemoteController(
        pollInterval: pollInterval,
        pollingEnabled: false,
        apiClientFactory: (baseUrl) => IptvnatorApiClient(
          baseUrl: baseUrl,
          client: MockClient(
            (_) async => http.Response(
              '{"portal":"${supportsVolume ? 'm3u' : 'xtream'}","isLiveView":true,"channelName":"News","channelNumber":3,"epgTitle":"Current programme","epgStart":"2026-12-11T09:45:00.000Z","epgEnd":"2026-12-11T12:15:00.000Z","supportsVolume":$supportsVolume,"muted":false}',
              200,
            ),
          ),
        ),
      )..initialize(),
      child: const MaterialApp(home: RemoteScreen()),
    );

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'security_notice_seen': true});
  });

  testWidgets('remote displays three panels without scrolling', (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_remoteApp());
    await tester.pumpAndSettle();

    expect(find.text('NOW PLAYING'), findsOneWidget);
    expect(find.byTooltip('Connection settings'), findsOneWidget);
    expect(find.text('CHANNEL NUMBER'), findsOneWidget);
    final nowPlayingPanel = tester.getSize(
      find
          .ancestor(
            of: find.text('NOW PLAYING'),
            matching: find.byType(RemotePanel),
          )
          .first,
    );
    final remotePanel = tester.getSize(
      find
          .ancestor(
            of: find.byTooltip('Connection settings'),
            matching: find.byType(RemotePanel),
          )
          .first,
    );
    final keypadPanel = tester.getSize(
      find
          .ancestor(
            of: find.text('CHANNEL NUMBER'),
            matching: find.byType(RemotePanel),
          )
          .first,
    );
    expect(remotePanel.width, closeTo(nowPlayingPanel.width, 0.1));
    expect(keypadPanel.width, closeTo(nowPlayingPanel.width, 0.1));
    expect(find.byType(SingleChildScrollView), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('now-playing status aligns right and omits EPG timestamps', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'security_notice_seen': true,
      'pc_ip_address': '192.168.1.4',
      'pc_port_number': 8765,
    });
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_remoteApp());
    await tester.pumpAndSettle();

    expect(find.text('Current programme'), findsOneWidget);
    expect(find.textContaining('2026-12-11T09:45:00.000Z'), findsNothing);
    expect(find.textContaining('2026-12-11T12:15:00.000Z'), findsNothing);
    expect(
      tester.getRect(find.text('M3U live')).right,
      closeTo(tester.getRect(find.text('m3u')).right, 0.1),
    );
  });

  testWidgets('first use shows and acknowledges the local-network notice', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_remoteApp());
    await tester.pumpAndSettle();
    expect(find.text('Local network security'), findsOneWidget);
    expect(
      find.textContaining('no authentication or encryption'),
      findsOneWidget,
    );
    await tester.tap(find.text('GOT IT'));
    await tester.pumpAndSettle();

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool('security_notice_seen'), isTrue);
  });

  testWidgets('keypad appends, deletes, clears and gates OK', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_remoteApp());
    await tester.pumpAndSettle();

    final okButton = tester.widget<TextButton>(
      find.ancestor(
        of: find.text('OK'),
        matching: find.byType(TextButton),
      ),
    );
    expect(okButton.onPressed, isNull);

    await tester.tap(find.text('3'));
    await tester.pump();
    expect(find.text('3   –   –   –'), findsOneWidget);

    var enabledOkButton = tester.widget<TextButton>(
      find.ancestor(
        of: find.text('OK'),
        matching: find.byType(TextButton),
      ),
    );
    expect(enabledOkButton.onPressed, isNotNull);

    await tester.tap(find.text('DEL'));
    await tester.pump();
    expect(find.text('–   –   –   –'), findsOneWidget);

    enabledOkButton = tester.widget<TextButton>(
      find.ancestor(
        of: find.text('OK'),
        matching: find.byType(TextButton),
      ),
    );
    expect(enabledOkButton.onPressed, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('settings validates, saves values, and can be cancelled', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_remoteApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Connection settings'));
    await tester.pumpAndSettle();

    expect(find.text('Connection Settings'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('settings-ip-address')),
      'http://192.168.1.4',
    );
    await tester.tap(find.text('SAVE'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid IPv4 address.'), findsOneWidget);
    expect(find.text('Connection Settings'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('settings-ip-address')),
      '192.168.1.4',
    );
    await tester.enterText(
      find.byKey(const ValueKey('settings-port-number')),
      '65536',
    );
    await tester.tap(find.text('SAVE'));
    await tester.pumpAndSettle();
    expect(
        find.text('Port must be an integer from 1 to 65535.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('settings-port-number')),
      '8765',
    );
    await tester.tap(find.text('SAVE'));
    await tester.pumpAndSettle();
    expect(find.text('Connection Settings'), findsNothing);

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('pc_ip_address'), '192.168.1.4');
    expect(preferences.getInt('pc_port_number'), 8765);

    await tester.tap(find.byTooltip('Connection settings'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('settings-ip-address')),
      '10.0.0.5',
    );
    await tester.tap(find.text('CANCEL'));
    await tester.pumpAndSettle();
    expect(preferences.getString('pc_ip_address'), '192.168.1.4');
  });

  testWidgets('volume controls are disabled when IPTVnator lacks support', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'pc_ip_address': '192.168.1.4',
      'pc_port_number': 8765,
      'security_notice_seen': true,
    });
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_remoteApp(supportsVolume: false));
    await tester.pumpAndSettle();

    IconButton control(String tooltip) => tester.widget<IconButton>(
          find.ancestor(
            of: find.byTooltip(tooltip),
            matching: find.byType(IconButton),
          ),
        );
    final volumeUp = control('Volume up');
    final volumeDown = control('Volume down');
    final mute = control('Mute');
    expect(volumeUp.onPressed, isNull);
    expect(volumeDown.onPressed, isNull);
    expect(mute.onPressed, isNull);
  });
}
