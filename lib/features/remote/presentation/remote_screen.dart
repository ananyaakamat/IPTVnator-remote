import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../app/theme/app_theme.dart';
import '../data/remote_settings_store.dart';
import '../state/remote_controller.dart';
import 'widgets/circular_remote_panel.dart';
import 'widgets/connection_settings_dialog.dart';
import 'widgets/information_dialog.dart';
import 'widgets/now_playing_panel.dart';
import 'widgets/numeric_keypad_panel.dart';
import 'widgets/status_footer.dart';

class RemoteScreen extends StatefulWidget {
  const RemoteScreen({super.key});

  @override
  State<RemoteScreen> createState() => _RemoteScreenState();
}

class _RemoteScreenState extends State<RemoteScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
    ]);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_showFirstUseSecurityNotice());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    context.read<RemoteController>().setForeground(
          state == AppLifecycleState.resumed,
        );
  }

  Future<void> _showFirstUseSecurityNotice() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      if (preferences.getBool('security_notice_seen') == true || !mounted) {
        return;
      }
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          backgroundColor: AppColors.secondaryPanel,
          title: const Text('Local network security'),
          content: const Text(
            'Use only on trusted local Wi-Fi. IPTVnator remote control has no authentication or encryption. Never expose its port to the internet.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('GOT IT'),
            ),
          ],
        ),
      );
      await preferences.setBool('security_notice_seen', true);
    } on Exception catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to load the security notice: $error')),
        );
      }
    }
  }

  Future<void> _openSettings(RemoteController controller) async {
    final saved = await showDialog<RemoteConnectionSettings>(
      context: context,
      builder: (context) => ConnectionSettingsDialog(
        initialSettings: controller.settings,
        onSave: controller.saveSettings,
      ),
    );
    if (saved != null && mounted) {
      controller.startPolling();
    }
  }

  Future<void> _showInformation() => showDialog<void>(
        context: context,
        builder: (context) => const InformationDialog(),
      );

  @override
  Widget build(BuildContext context) {
    return Consumer<RemoteController>(
      builder: (context, controller, _) => Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final scale =
                  (constraints.maxHeight / 760).clamp(0.72, 1.0).toDouble();
              final spacing = 8.0 * scale;
              final isCompact = constraints.maxHeight < 700;
              return Padding(
                padding:
                    EdgeInsets.fromLTRB(12 * scale, 8 * scale, 12 * scale, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      flex: isCompact ? 24 : 17,
                      child: NowPlayingPanel(
                        scale: scale,
                        portalLabel: controller.portalLabel,
                        portal: controller.status?.portal ?? 'unknown',
                        channelName: controller.status?.channelName,
                        channelNumber: controller.status?.channelNumber,
                        programme: controller.status?.epgTitle,
                        isLive: controller.isLive,
                        isConnected: controller.isConnected,
                      ),
                    ),
                    SizedBox(height: spacing),
                    Expanded(
                      flex: isCompact ? 31 : 37,
                      child: CircularRemotePanel(
                        onChannelUp: controller.channelUp,
                        onChannelDown: controller.channelDown,
                        onVolumeDown: controller.volumeDown,
                        onMute: controller.toggleMute,
                        onVolumeUp: controller.volumeUp,
                        onInformation: _showInformation,
                        onSettings: () => _openSettings(controller),
                        supportsVolume: controller.supportsVolume,
                        muted: controller.status?.muted == true,
                        busy: controller.isBusy,
                      ),
                    ),
                    SizedBox(height: spacing),
                    Expanded(
                      flex: isCompact ? 45 : 44,
                      child: NumericKeypadPanel(
                        input: controller.numericInput,
                        busy: controller.isBusy,
                        canRecall: controller.canRecall,
                        scale: scale,
                        onDigit: controller.appendDigit,
                        onDelete: controller.deleteDigit,
                        onClear: controller.clearDigits,
                        onSubmit: controller.submitChannelNumber,
                        onRecall: controller.recall,
                      ),
                    ),
                    SizedBox(height: 22 * scale),
                    StatusFooter(
                      text: controller.actionMessage ?? controller.footerText,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        backgroundColor: AppColors.background,
      ),
    );
  }
}
