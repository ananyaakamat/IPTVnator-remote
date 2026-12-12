import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';

class InformationDialog extends StatelessWidget {
  const InformationDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.secondaryPanel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.border),
      ),
      title: const Text('IPTVnator Remote – Information'),
      scrollable: true,
      content: const Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _InformationHeading('1. Network Requirements'),
          SizedBox(height: 6),
          Text(
            'The Android remote and IPTVnator desktop application must be '
            'connected to the same Wi-Fi network for communication to work.',
          ),
          SizedBox(height: 18),
          _InformationHeading('2. IPTVnator Desktop Configuration'),
          SizedBox(height: 6),
          Text(
            'To connect the Android remote to IPTVnator:\n'
            '1. Open the IPTVnator desktop application.\n'
            '2. Navigate to Settings > Remote.\n'
            '3. Enable the Remote option.\n'
            '4. Note the IP address and port number displayed in IPTVnator.\n'
            '5. Open IPTVnator Remote on your Android phone.\n'
            '6. Open Settings and enter the same IP address and port number.\n\n'
            'If IPTVnator displays a different port from the Android remote’s '
            'default (8765), update the port in the Android app settings.',
          ),
          SizedBox(height: 18),
          _InformationHeading('3. Volume Control – Important Information'),
          SizedBox(height: 6),
          Text(
            'Volume up, down, and mute work with IPTVnator’s built-in web '
            'players in the M3U player. The Android remote enables these '
            'buttons only when IPTVnator reports volume support.\n\n'
            'External players such as MPV and VLC (including the embedded '
            'MPV engine) keep their own volume controls. Xtream and Stalker '
            'portal views currently pass channel commands only, so volume '
            'control is not available there. Use the player’s own controls '
            'when the remote’s volume buttons are unavailable.',
          ),
          SizedBox(height: 12),
          _InformationHeading('Global Favorites limitation'),
          SizedBox(height: 6),
          Text(
            'Volume control does not work when a channel is played under '
            'Global Favorites. This is a limitation of IPTVnator itself, '
            'not a problem with IPTVnator Remote.',
          ),
          SizedBox(height: 18),
          _InformationHeading('4. RECALL Button'),
          SizedBox(height: 6),
          Text(
            'RECALL switches between the two most recently observed live '
            'channels. It becomes available after IPTVnator reports a second '
            'channel and alternates between those channels as each selection '
            'is seen. The history is cleared when live playback is lost or '
            'the portal changes.',
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('CLOSE'),
        ),
      ],
    );
  }
}

class _InformationHeading extends StatelessWidget {
  const _InformationHeading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.primaryText,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}
