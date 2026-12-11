import 'package:flutter_test/flutter_test.dart';
import 'package:iptvnator_remote/features/remote/data/remote_settings_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('RemoteConnectionSettings validation', () {
    test('accepts IPv4 addresses and rejects URLs and non-IPv4 values', () {
      expect(RemoteConnectionSettings.isValidIpv4('192.168.1.4'), isTrue);
      expect(RemoteConnectionSettings.isValidIpv4('10.0.0.1'), isTrue);
      expect(
          RemoteConnectionSettings.isValidIpv4('http://192.168.1.4'), isFalse);
      expect(RemoteConnectionSettings.isValidIpv4('192.168.1.4/path'), isFalse);
      expect(RemoteConnectionSettings.isValidIpv4(' 192.168.1.4'), isFalse);
      expect(RemoteConnectionSettings.isValidIpv4('example.local'), isFalse);
      expect(RemoteConnectionSettings.isValidIpv4('::1'), isFalse);
    });

    test('accepts only integer ports in the valid range', () {
      expect(RemoteConnectionSettings.isValidPort('1'), isTrue);
      expect(RemoteConnectionSettings.isValidPort('65535'), isTrue);
      expect(RemoteConnectionSettings.isValidPort('0'), isFalse);
      expect(RemoteConnectionSettings.isValidPort('65536'), isFalse);
      expect(RemoteConnectionSettings.isValidPort('80.5'), isFalse);
      expect(RemoteConnectionSettings.isValidPort(' 80'), isFalse);
    });
  });

  test('loads defaults and persists connection settings', () async {
    SharedPreferences.setMockInitialValues({});
    final store = RemoteSettingsStore();

    expect(await store.load(), RemoteConnectionSettings.empty);
    const saved =
        RemoteConnectionSettings(ipAddress: '192.168.1.4', port: 8765);
    await store.save(saved);

    expect(await store.load(), saved);
  });
}
