class RemoteStatusDto {
  const RemoteStatusDto({
    required this.portal,
    required this.isLiveView,
    this.channelName,
    this.channelNumber,
    this.epgTitle,
    this.epgStart,
    this.epgEnd,
    this.supportsVolume,
    this.volume,
    this.muted,
    this.updatedAt,
  });

  final String portal;
  final bool isLiveView;
  final String? channelName;
  final int? channelNumber;
  final String? epgTitle;
  final String? epgStart;
  final String? epgEnd;
  final bool? supportsVolume;
  final double? volume;
  final bool? muted;
  final String? updatedAt;

  factory RemoteStatusDto.fromJson(Map<String, dynamic> json) {
    final portal = json['portal'];
    if (portal is! String ||
        !const {'m3u', 'xtream', 'stalker', 'unknown'}.contains(portal)) {
      throw const FormatException('Invalid remote status portal.');
    }

    final isLiveView = json['isLiveView'];
    if (isLiveView is! bool) {
      throw const FormatException('Invalid remote status isLiveView.');
    }

    return RemoteStatusDto(
      portal: portal,
      isLiveView: isLiveView,
      channelName: _optionalString(json, 'channelName'),
      channelNumber: _optionalInteger(json, 'channelNumber'),
      epgTitle: _optionalString(json, 'epgTitle'),
      epgStart: _optionalString(json, 'epgStart'),
      epgEnd: _optionalString(json, 'epgEnd'),
      supportsVolume: _optionalBoolean(json, 'supportsVolume'),
      volume: _optionalNumber(json, 'volume'),
      muted: _optionalBoolean(json, 'muted'),
      updatedAt: _optionalString(json, 'updatedAt'),
    );
  }

  static String? _optionalString(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value == null) return null;
    if (value is String) return value;
    throw FormatException('Invalid remote status $key.');
  }

  static int? _optionalInteger(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value == null) return null;
    if (value is int) return value;
    if (value is num && value.isFinite && value == value.roundToDouble()) {
      return value.toInt();
    }
    throw FormatException('Invalid remote status $key.');
  }

  static bool? _optionalBoolean(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value == null) return null;
    if (value is bool) return value;
    throw FormatException('Invalid remote status $key.');
  }

  static double? _optionalNumber(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value == null) return null;
    if (value is num && value.isFinite) return value.toDouble();
    throw FormatException('Invalid remote status $key.');
  }
}
