import '../data/remote_status_dto.dart';
import 'channel_snapshot.dart';

class RecallController {
  ChannelSnapshot? _current;
  ChannelSnapshot? _previous;

  ChannelSnapshot? get current => _current;
  ChannelSnapshot? get previous => _previous;

  void observe(RemoteStatusDto status) {
    if (!status.isLiveView ||
        status.portal == 'unknown' ||
        status.channelNumber == null ||
        status.channelNumber! < 1) {
      clear();
      return;
    }

    final next = ChannelSnapshot.fromStatus(status);
    final current = _current;
    if (current == null) {
      _current = next;
      return;
    }
    if (current.portal != next.portal) {
      _current = next;
      _previous = null;
      return;
    }
    if (current.sameChannel(next)) return;

    _previous = current;
    _current = next;
  }

  void clear() {
    _current = null;
    _previous = null;
  }
}
