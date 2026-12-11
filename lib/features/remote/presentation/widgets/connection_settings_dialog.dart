import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../data/remote_settings_store.dart';

class ConnectionSettingsDialog extends StatefulWidget {
  const ConnectionSettingsDialog({
    required this.initialSettings,
    required this.onSave,
    super.key,
  });

  final RemoteConnectionSettings initialSettings;
  final Future<void> Function(RemoteConnectionSettings settings) onSave;

  @override
  State<ConnectionSettingsDialog> createState() =>
      _ConnectionSettingsDialogState();
}

class _ConnectionSettingsDialogState extends State<ConnectionSettingsDialog> {
  late final TextEditingController _ipController;
  late final TextEditingController _portController;
  String? _errorMessage;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _ipController =
        TextEditingController(text: widget.initialSettings.ipAddress);
    _portController =
        TextEditingController(text: widget.initialSettings.port.toString());
  }

  @override
  void dispose() {
    _ipController.dispose();
    _portController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final ipAddress = _ipController.text;
    final portText = _portController.text;
    if (!RemoteConnectionSettings.isValidIpv4(ipAddress)) {
      setState(() => _errorMessage = 'Enter a valid IPv4 address.');
      return;
    }
    if (!RemoteConnectionSettings.isValidPort(portText)) {
      setState(
          () => _errorMessage = 'Port must be an integer from 1 to 65535.');
      return;
    }

    setState(() {
      _saving = true;
      _errorMessage = null;
    });
    final settings = RemoteConnectionSettings(
      ipAddress: ipAddress,
      port: int.parse(portText),
    );
    try {
      await widget.onSave(settings);
      if (mounted) {
        Navigator.of(context).pop(settings);
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Unable to save settings: $error';
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.secondaryPanel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.border),
      ),
      title: const Text('Connection Settings'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Use only on a trusted local network. Do not expose the IPTVnator port to the internet.',
              style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const ValueKey('settings-ip-address'),
              controller: _ipController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'IP Address',
                hintText: '192.168.1.4',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('settings-port-number'),
              controller: _portController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Port Number',
                border: OutlineInputBorder(),
              ),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorMessage!,
                style: const TextStyle(color: AppColors.error, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('CANCEL'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('SAVE'),
        ),
      ],
    );
  }
}
