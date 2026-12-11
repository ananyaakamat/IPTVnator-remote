import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/iptvnator_api_client.dart';
import '../data/remote_settings_store.dart';
import '../data/remote_status_dto.dart';
import '../domain/channel_snapshot.dart';
import '../domain/recall_controller.dart';

typedef IptvnatorApiClientFactory = IptvnatorApiClient Function(String baseUrl);

class RemoteController extends ChangeNotifier {
  RemoteController({
    RemoteSettingsStore? settingsStore,
    IptvnatorApiClientFactory? apiClientFactory,
    this.pollInterval = const Duration(seconds: 2),
    this.confirmationTimeout = const Duration(seconds: 6),
    this.footerRefreshInterval = const Duration(minutes: 1),
    this.pollingEnabled = true,
  })  : _settingsStore = settingsStore ?? RemoteSettingsStore(),
        _apiClientFactory = apiClientFactory ??
            ((baseUrl) => IptvnatorApiClient(baseUrl: baseUrl));

  final RemoteSettingsStore _settingsStore;
  final IptvnatorApiClientFactory _apiClientFactory;
  final RecallController _recallController = RecallController();
  final Duration pollInterval;
  final Duration confirmationTimeout;
  final Duration footerRefreshInterval;
  final bool pollingEnabled;

  RemoteConnectionSettings _settings = RemoteConnectionSettings.empty;
  IptvnatorApiClient? _apiClient;
  RemoteStatusDto? _status;
  DateTime? _lastSuccessfulRefresh;
  DateTime? _displayedLastSuccessfulRefresh;
  Timer? _pollTimer;
  Timer? _footerTimer;
  Future<void>? _refreshInProgress;
  bool _isConnected = false;
  bool _isForeground = true;
  bool _isBusy = false;
  bool _disposed = false;
  String? _errorMessage;
  String? _actionMessage;
  String _numericInput = '';

  RemoteConnectionSettings get settings => _settings;
  RemoteStatusDto? get status => _status;
  DateTime? get lastSuccessfulRefresh => _lastSuccessfulRefresh;
  bool get isConnected => _isConnected;
  bool get isBusy => _isBusy;
  String? get errorMessage => _errorMessage;
  String? get actionMessage => _actionMessage;
  String get numericInput => _numericInput;
  bool get canSubmitNumber => _numericInput.isNotEmpty && !_isBusy;
  bool get supportsVolume => _status?.supportsVolume == true;
  bool get isLive => _status?.isLiveView == true;
  bool get canRecall => _recallController.previous != null && !_isBusy;
  ChannelSnapshot? get currentChannel => _recallController.current;
  ChannelSnapshot? get previousChannel => _recallController.previous;

  String get portalLabel => switch (_status?.portal) {
        'm3u' => 'M3U live',
        'xtream' => 'Xtream live',
        'stalker' => 'Stalker live',
        _ => 'Waiting for playback',
      };

  String get footerText {
    if (_settings.ipAddress.isEmpty) return 'Configure IPTVnator in settings';
    if (_actionMessage != null) return _actionMessage!;
    if (!_isConnected) return 'Disconnected · ${_errorMessage ?? "Connecting"}';
    final time = _displayedLastSuccessfulRefresh;
    if (time == null) return 'Connected';
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    final second = time.second.toString().padLeft(2, '0');
    return 'Updated $hour:$minute:$second';
  }

  Future<void> initialize() async {
    try {
      _settings = await _settingsStore.load();
      _replaceApiClient();
      _startFooterTimer();
      if (!_disposed) notifyListeners();
      if (pollingEnabled) {
        startPolling();
      } else {
        unawaited(refreshStatus());
      }
    } on Exception catch (error) {
      _errorMessage = 'Unable to load connection settings: $error';
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> saveSettings(RemoteConnectionSettings settings) async {
    await _settingsStore.save(settings);
    _pollTimer?.cancel();
    _pollTimer = null;
    _settings = settings;
    _status = null;
    _recallController.clear();
    _numericInput = '';
    _lastSuccessfulRefresh = null;
    _displayedLastSuccessfulRefresh = null;
    _isConnected = false;
    _errorMessage = null;
    _actionMessage = null;
    _replaceApiClient();
    if (!_disposed) notifyListeners();
  }

  void startPolling() {
    if (!pollingEnabled ||
        !_isForeground ||
        _apiClient == null ||
        _pollTimer != null) {
      return;
    }
    unawaited(refreshStatus());
    _pollTimer = Timer.periodic(pollInterval, (_) {
      if (!_isForeground || _disposed) return;
      unawaited(refreshStatus());
    });
  }

  void setForeground(bool foreground) {
    if (_isForeground == foreground) return;
    _isForeground = foreground;
    if (foreground) {
      startPolling();
    } else {
      _pollTimer?.cancel();
      _pollTimer = null;
    }
  }

  Future<void> refreshStatus() {
    if (_apiClient == null) return Future<void>.value();
    final ongoing = _refreshInProgress;
    if (ongoing != null) return ongoing;

    final completion = Completer<void>();
    _refreshInProgress = completion.future;
    unawaited(_completeRefresh(completion));
    return completion.future;
  }

  Future<void> _completeRefresh(Completer<void> completion) async {
    try {
      await _fetchStatus();
    } finally {
      if (identical(_refreshInProgress, completion.future)) {
        _refreshInProgress = null;
      }
      completion.complete();
    }
  }

  Future<void> channelUp() => _changeChannel(
        (client) => client.channelUp(),
        'Channel up',
      );

  Future<void> channelDown() => _changeChannel(
        (client) => client.channelDown(),
        'Channel down',
      );

  Future<void> volumeUp() {
    if (!supportsVolume) return Future<void>.value();
    return _runAction(
      (client) => client.volumeUp(),
      confirmation: false,
      actionName: 'Volume up',
    );
  }

  Future<void> volumeDown() {
    if (!supportsVolume) return Future<void>.value();
    return _runAction(
      (client) => client.volumeDown(),
      confirmation: false,
      actionName: 'Volume down',
    );
  }

  Future<void> toggleMute() {
    if (!supportsVolume) return Future<void>.value();
    return _runAction(
      (client) => client.toggleMute(),
      confirmation: false,
      actionName: 'Mute',
    );
  }

  Future<void> submitChannelNumber() async {
    if (!canSubmitNumber) return;
    final number = int.tryParse(_numericInput);
    if (number == null || number < 1) {
      _actionMessage = 'Enter a channel position greater than zero.';
      notifyListeners();
      return;
    }

    final portal = _status?.portal;
    await _runAction(
      (client) => client.selectChannelByNumber(number),
      actionName: 'Channel selection',
      confirmation: true,
      isConfirmed: () =>
          _status?.isLiveView == true &&
          _status?.channelNumber == number &&
          (portal == null || _status?.portal == portal),
      onConfirmed: () => _numericInput = '',
    );
  }

  Future<void> recall() async {
    final target = _recallController.previous;
    if (target == null || _isBusy) return;
    await _runAction(
      (client) => client.selectChannelByNumber(target.position),
      actionName: 'Recall',
      confirmation: true,
      isConfirmed: () => target.matches(_status),
    );
  }

  Future<void> _changeChannel(
    Future<void> Function(IptvnatorApiClient client) command,
    String actionName,
  ) async {
    final before = _status;
    await _runAction(
      command,
      actionName: actionName,
      confirmation: true,
      isConfirmed: () => _hasChannelChanged(before, _status),
    );
  }

  Future<void> _runAction(
    Future<void> Function(IptvnatorApiClient client) command, {
    required String actionName,
    required bool confirmation,
    bool Function()? isConfirmed,
    VoidCallback? onConfirmed,
  }) async {
    final client = _apiClient;
    if (_isBusy) return;
    if (client == null) {
      _actionMessage = 'Configure an IPTVnator connection in settings.';
      notifyListeners();
      return;
    }

    _isBusy = true;
    _actionMessage = null;
    notifyListeners();
    try {
      await command(client);
      if (!confirmation) {
        await refreshStatus();
        return;
      }

      await refreshStatus();
      if (isConfirmed!()) {
        onConfirmed?.call();
        return;
      }

      final deadline = DateTime.now().add(confirmationTimeout);
      while (DateTime.now().isBefore(deadline)) {
        await Future<void>.delayed(pollInterval);
        await refreshStatus();
        if (isConfirmed()) {
          onConfirmed?.call();
          return;
        }
      }
      _actionMessage = '$actionName was not confirmed by IPTVnator status.';
    } on Exception catch (error) {
      _actionMessage = '$actionName failed: $error';
    } finally {
      _isBusy = false;
      if (!_disposed) notifyListeners();
    }
  }

  static bool _hasChannelChanged(
    RemoteStatusDto? before,
    RemoteStatusDto? after,
  ) {
    if (after == null) return false;
    if (before == null) return after.isLiveView && after.channelNumber != null;
    return before.portal != after.portal ||
        before.channelNumber != after.channelNumber;
  }

  Future<void> _fetchStatus() async {
    try {
      final status = await _apiClient!.getStatus();
      _status = status;
      _recallController.observe(status);
      _lastSuccessfulRefresh = DateTime.now();
      _displayedLastSuccessfulRefresh ??= _lastSuccessfulRefresh;
      _isConnected = true;
      _errorMessage = null;
    } on Exception catch (error) {
      _isConnected = false;
      _errorMessage =
          'Check that IPTVnator is running, Remote Control is enabled, and both devices share Wi-Fi. ($error)';
    }
    if (!_disposed) notifyListeners();
  }

  void appendDigit(String digit) {
    if (_isBusy || digit.length != 1 || !_isAsciiDigit(digit)) return;
    if (_numericInput.length >= 4) return;
    _numericInput += digit;
    notifyListeners();
  }

  void deleteDigit() {
    if (_isBusy || _numericInput.isEmpty) return;
    _numericInput = _numericInput.substring(0, _numericInput.length - 1);
    notifyListeners();
  }

  void clearDigits() {
    if (_isBusy || _numericInput.isEmpty) return;
    _numericInput = '';
    notifyListeners();
  }

  static bool _isAsciiDigit(String value) =>
      value.codeUnitAt(0) >= 48 && value.codeUnitAt(0) <= 57;

  void _replaceApiClient() {
    _apiClient?.close();
    _apiClient = _settings.ipAddress.isEmpty
        ? null
        : _apiClientFactory(_settings.baseUrl);
  }

  void _startFooterTimer() {
    if (_disposed) return;
    _footerTimer?.cancel();
    _footerTimer = Timer.periodic(footerRefreshInterval, (_) {
      if (_disposed) return;
      final refreshedAt = _lastSuccessfulRefresh;
      if (refreshedAt == _displayedLastSuccessfulRefresh) return;
      _displayedLastSuccessfulRefresh = refreshedAt;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _pollTimer?.cancel();
    _footerTimer?.cancel();
    _apiClient?.close();
    super.dispose();
  }
}
