import 'package:flutter_test/flutter_test.dart';
import 'package:iptvnator_remote/features/remote/data/remote_status_dto.dart';
import 'package:iptvnator_remote/features/remote/domain/recall_controller.dart';

RemoteStatusDto _status({
  String portal = 'm3u',
  bool isLiveView = true,
  int? channelNumber = 1,
  String? channelName = 'Channel A',
}) =>
    RemoteStatusDto(
      portal: portal,
      isLiveView: isLiveView,
      channelNumber: channelNumber,
      channelName: channelName,
    );

void main() {
  test('tracks confirmed channel changes and toggles A/B repeatedly', () {
    final recall = RecallController();
    recall.observe(_status());
    expect(recall.current?.position, 1);
    expect(recall.previous, isNull);

    recall.observe(_status(channelNumber: 2, channelName: 'Channel B'));
    expect(recall.current?.position, 2);
    expect(recall.previous?.position, 1);

    recall.observe(_status(channelNumber: 2, channelName: 'Channel B'));
    expect(recall.previous?.position, 1);

    recall.observe(_status(channelNumber: 1));
    expect(recall.current?.position, 1);
    expect(recall.previous?.position, 2);

    recall.observe(_status(channelNumber: 2, channelName: 'Channel B'));
    expect(recall.current?.position, 2);
    expect(recall.previous?.position, 1);
  });

  test('ignores channel-name changes at the same portal position', () {
    final recall = RecallController();
    recall.observe(_status(channelNumber: 6, channelName: 'Channel 6'));
    recall.observe(_status(channelNumber: 10, channelName: 'Channel 10'));

    recall.observe(
      _status(channelNumber: 10, channelName: 'Channel 10 - Updated'),
    );

    expect(recall.current?.position, 10);
    expect(recall.previous?.position, 6);
  });

  test('invalidates history when live view is lost or portal changes', () {
    final recall = RecallController();
    recall.observe(_status());
    recall.observe(_status(channelNumber: 2, channelName: 'Channel B'));
    expect(recall.previous, isNotNull);

    recall.observe(_status(portal: 'xtream'));
    expect(recall.current?.portal, 'xtream');
    expect(recall.previous, isNull);

    recall.observe(_status(portal: 'xtream', channelNumber: 2));
    recall.observe(_status(portal: 'xtream', isLiveView: false));
    expect(recall.current, isNull);
    expect(recall.previous, isNull);
  });
}
