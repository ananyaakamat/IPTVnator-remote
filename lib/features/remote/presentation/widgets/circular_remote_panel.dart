import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import 'remote_panel.dart';

class CircularRemotePanel extends StatelessWidget {
  const CircularRemotePanel({
    required this.onChannelUp,
    required this.onChannelDown,
    required this.onVolumeDown,
    required this.onMute,
    required this.onVolumeUp,
    required this.onInformation,
    required this.onSettings,
    required this.supportsVolume,
    required this.muted,
    required this.busy,
    super.key,
  });

  final VoidCallback onChannelUp;
  final VoidCallback onChannelDown;
  final VoidCallback onVolumeDown;
  final VoidCallback onMute;
  final VoidCallback onVolumeUp;
  final VoidCallback onInformation;
  final VoidCallback onSettings;
  final bool supportsVolume;
  final bool muted;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return RemotePanel(
      padding: const EdgeInsets.all(8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final diameter = math.min(
            constraints.maxWidth - 16,
            constraints.maxHeight - 8,
          );
          final innerRadius = diameter * 0.26 / 2;
          final outerRadius = diameter / 2;
          final controlRadius = (innerRadius + outerRadius) / 2;
          return Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                top: -4,
                left: -4,
                child: IconButton(
                  tooltip: 'Information',
                  onPressed: onInformation,
                  icon: const Icon(Icons.info_outline),
                  color: AppColors.secondaryText,
                ),
              ),
              Positioned(
                top: -4,
                right: -4,
                child: IconButton(
                  tooltip: 'Connection settings',
                  onPressed: onSettings,
                  icon: const Icon(Icons.settings_outlined),
                  color: AppColors.secondaryText,
                ),
              ),
              Container(
                width: diameter,
                height: diameter,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.border.withOpacity(0.95),
                    width: 1.2,
                  ),
                  gradient: const RadialGradient(
                    center: Alignment(0, -0.4),
                    radius: 0.95,
                    colors: [Color(0xFF173B4D), Color(0xFF0A1924)],
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x33128DAA),
                      blurRadius: 14,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Center(
                      child: Transform.translate(
                        offset: Offset(0, -controlRadius),
                        child: _PadButton(
                          text: 'CH ↑',
                          onPressed: onChannelUp,
                          busy: busy,
                          large: true,
                        ),
                      ),
                    ),
                    Center(
                      child: Transform.translate(
                        offset: Offset(0, controlRadius),
                        child: _PadButton(
                          text: 'CH ↓',
                          onPressed: onChannelDown,
                          busy: busy,
                          large: true,
                        ),
                      ),
                    ),
                    Center(
                      child: Transform.translate(
                        offset: Offset(-controlRadius, 0),
                        child: _PadButton(
                          icon: Icons.volume_down_rounded,
                          onPressed: onVolumeDown,
                          enabled: supportsVolume,
                          busy: busy,
                          tooltip: 'Volume down',
                        ),
                      ),
                    ),
                    Center(
                      child: Transform.translate(
                        offset: Offset(controlRadius, 0),
                        child: _PadButton(
                          icon: Icons.volume_up_rounded,
                          onPressed: onVolumeUp,
                          enabled: supportsVolume,
                          busy: busy,
                          tooltip: 'Volume up',
                        ),
                      ),
                    ),
                    Container(
                      width: diameter * 0.26,
                      height: diameter * 0.26,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.border.withOpacity(0.8),
                        ),
                        gradient: const RadialGradient(
                          colors: [Color(0xFF071722), Color(0xFF06111A)],
                        ),
                      ),
                      child: IconButton(
                        tooltip: muted ? 'Unmute' : 'Mute',
                        onPressed: supportsVolume && !busy ? onMute : null,
                        icon: Icon(
                          muted
                              ? Icons.volume_off_rounded
                              : Icons.volume_mute_rounded,
                          size: diameter * 0.105,
                        ),
                        color: AppColors.primaryText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PadButton extends StatelessWidget {
  const _PadButton({
    required this.onPressed,
    required this.busy,
    this.text,
    this.icon,
    this.enabled = true,
    this.large = false,
    this.tooltip,
  });

  final VoidCallback onPressed;
  final bool busy;
  final String? text;
  final IconData? icon;
  final bool enabled;
  final bool large;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final child = text != null
        ? Text(
            text!,
            style: TextStyle(
              color: AppColors.primaryText,
              fontSize: large ? 22.5 : 37.5,
              fontWeight: FontWeight.w700,
            ),
          )
        : Icon(icon, size: 43.5, color: AppColors.primaryText);
    return IconButton(
      tooltip: tooltip,
      onPressed: enabled && !busy ? onPressed : null,
      icon: child,
      style: IconButton.styleFrom(
        minimumSize: const Size(44, 44),
        foregroundColor: AppColors.primaryText,
        disabledForegroundColor: AppColors.disabled,
      ),
    );
  }
}
