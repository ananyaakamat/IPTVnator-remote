import 'package:flutter_test/flutter_test.dart';
import 'package:iptvnator_remote/features/remote/data/remote_status_dto.dart';

void main() {
  test('parses all fields from the verified IPTVnator status shape', () {
    final status = RemoteStatusDto.fromJson({
      'portal': 'm3u',
      'isLiveView': true,
      'channelName': 'News',
      'channelNumber': 3,
      'epgTitle': 'Current programme',
      'epgStart': '2026-12-11T12:00:00Z',
      'epgEnd': '2026-12-11T13:00:00Z',
      'supportsVolume': true,
      'volume': 0.6,
      'muted': false,
      'updatedAt': '2026-12-11T12:30:00Z',
    });

    expect(status.portal, 'm3u');
    expect(status.isLiveView, isTrue);
    expect(status.channelName, 'News');
    expect(status.channelNumber, 3);
    expect(status.epgTitle, 'Current programme');
    expect(status.epgStart, '2026-12-11T12:00:00Z');
    expect(status.epgEnd, '2026-12-11T13:00:00Z');
    expect(status.supportsVolume, isTrue);
    expect(status.volume, 0.6);
    expect(status.muted, isFalse);
    expect(status.updatedAt, '2026-12-11T12:30:00Z');
  });

  test('allows optional fields to be absent', () {
    final status = RemoteStatusDto.fromJson({
      'portal': 'xtream',
      'isLiveView': false,
    });

    expect(status.channelName, isNull);
    expect(status.channelNumber, isNull);
    expect(status.supportsVolume, isNull);
  });

  test('rejects unknown portals and invalid field types', () {
    expect(
      () => RemoteStatusDto.fromJson({
        'portal': 'other',
        'isLiveView': true,
      }),
      throwsFormatException,
    );
    expect(
      () => RemoteStatusDto.fromJson({
        'portal': 'm3u',
        'isLiveView': 'true',
      }),
      throwsFormatException,
    );
    expect(
      () => RemoteStatusDto.fromJson({
        'portal': 'stalker',
        'isLiveView': true,
        'channelNumber': 2.5,
      }),
      throwsFormatException,
    );
  });
}
