import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

class RemoteConnectionSettings {
  const RemoteConnectionSettings({
    required this.ipAddress,
    required this.port,
  });

  static const defaultPort = 8765;
  static const empty = RemoteConnectionSettings(
    ipAddress: '',
    port: defaultPort,
  );

  final String ipAddress;
  final int port;

  String get baseUrl => 'http://$ipAddress:$port';

  @override
  bool operator ==(Object other) =>
      other is RemoteConnectionSettings &&
      other.ipAddress == ipAddress &&
      other.port == port;

  @override
  int get hashCode => Object.hash(ipAddress, port);

  static bool isValidIpv4(String value) {
    final address = InternetAddress.tryParse(value);
    return address != null && address.type == InternetAddressType.IPv4;
  }

  static bool isValidPort(String value) {
    if (!RegExp(r'^[0-9]+$').hasMatch(value)) {
      return false;
    }
    final port = int.tryParse(value);
    return port != null && port >= 1 && port <= 65535;
  }
}

class RemoteSettingsStore {
  static const _ipAddressKey = 'pc_ip_address';
  static const _portNumberKey = 'pc_port_number';

  Future<RemoteConnectionSettings> load() async {
    final preferences = await SharedPreferences.getInstance();
    return RemoteConnectionSettings(
      ipAddress: preferences.getString(_ipAddressKey) ?? '',
      port: preferences.getInt(_portNumberKey) ??
          RemoteConnectionSettings.defaultPort,
    );
  }

  Future<void> save(RemoteConnectionSettings settings) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_ipAddressKey, settings.ipAddress);
    await preferences.setInt(_portNumberKey, settings.port);
  }
}
