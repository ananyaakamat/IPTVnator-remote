import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import 'remote_panel.dart';

class NowPlayingPanel extends StatelessWidget {
  const NowPlayingPanel({
    this.scale = 1,
    required this.portalLabel,
    required this.portal,
    required this.channelName,
    required this.channelNumber,
    required this.programme,
    required this.isLive,
    required this.isConnected,
    super.key,
  });

  final double scale;
  final String portalLabel;
  final String portal;
  final String? channelName;
  final int? channelNumber;
  final String? programme;
  final bool isLive;
  final bool isConnected;

  @override
  Widget build(BuildContext context) {
    return RemotePanel(
      padding: EdgeInsets.symmetric(
        horizontal: 15 * scale,
        vertical: 11 * scale,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              const Text(
                'NOW PLAYING',
                style: TextStyle(
                  color: Color(0xFF73C6DC),
                  fontSize: 13,
                  letterSpacing: 1.8,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      width: 8 * scale,
                      height: 8 * scale,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isLive ? AppColors.active : AppColors.disabled,
                        boxShadow: isLive
                            ? const [
                                BoxShadow(
                                  color: Color(0x8035D69A),
                                  blurRadius: 8,
                                ),
                              ]
                            : null,
                      ),
                    ),
                    SizedBox(width: 8 * scale),
                    Flexible(
                      child: Text(
                        !isConnected
                            ? 'Disconnected'
                            : isLive
                                ? portalLabel
                                : 'Waiting for playback',
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                        style: TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 12 * scale,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Text(
            isLive
                ? (channelName ?? 'No live channel selected')
                : 'No live channel selected',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.primaryText,
              fontSize: 19 * scale,
              fontWeight: FontWeight.w700,
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  channelNumber == null ? 'CH —' : 'CH $channelNumber',
                  style: TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 13 * scale,
                  ),
                ),
              ),
              Text(
                portal,
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 13 * scale,
                ),
              ),
            ],
          ),
          Text(
            programme ?? 'Programme information unavailable',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: const Color(0xFFD4E4EC),
              fontSize: 14 * scale,
            ),
          ),
        ],
      ),
    );
  }
}
