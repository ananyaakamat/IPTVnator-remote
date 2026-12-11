import '../data/remote_status_dto.dart';

class ChannelSnapshot {
  const ChannelSnapshot({
    required this.portal,
    required this.position,
  });

  final String portal;
  final int position;

  factory ChannelSnapshot.fromStatus(RemoteStatusDto status) {
    final position = status.channelNumber;
    if (!status.isLiveView ||
        status.portal == 'unknown' ||
        position == null ||
        position < 1) {
      throw ArgumentError('Status does not identify a live channel.');
    }
    return ChannelSnapshot(
      portal: status.portal,
      position: position,
    );
  }

  bool matches(RemoteStatusDto? status) {
    return status != null &&
        status.isLiveView &&
        status.portal == portal &&
        status.channelNumber == position;
  }

  bool sameChannel(ChannelSnapshot other) =>
      portal == other.portal && position == other.position;
}
