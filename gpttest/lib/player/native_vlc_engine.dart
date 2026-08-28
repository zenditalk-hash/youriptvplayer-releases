import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:vlc_player/vlc_player.dart';

import '../core/models.dart';
import '../services/diagnostics_service.dart';

enum EngineStatus { idle, loading, playing, paused, buffering, retrying, failed }

class NativeVlcEngine extends ChangeNotifier {
  NativeVlcEngine({PlaybackSettings settings = const PlaybackSettings()})
      : _settings = settings,
        controller = VlcPlayerController(
          options: _instanceOptions(settings),
          eventThrottleInterval: const Duration(milliseconds: 250),
        ) {
    controller.addListener(_onVlcEvent);
  }

  final VlcPlayerController controller;
  PlaybackSettings _settings;
  MediaItem? _current;
  EngineStatus _status = EngineStatus.idle;
  int _attempt = 0;
  bool _isDisposed = false;
  Timer? _retryTimer;

  MediaItem? get current => _current;
  EngineStatus get status => _status;
  int get retryAttempt => _attempt;

  static List<String> _instanceOptions(PlaybackSettings settings) => <String>[
        '--network-caching=${settings.networkCachingMs}',
        '--live-caching=${settings.networkCachingMs}',
        '--file-caching=${settings.networkCachingMs}',
        '--http-reconnect',
        '--avcodec-hw=${settings.enableHardwareAcceleration ? 'any' : 'none'}',
        '--no-video-title-show',
      ];

  Future<void> play(MediaItem item, {Duration? startAt}) async {
    _retryTimer?.cancel();
    _current = item;
    _attempt = 0;
    _setStatus(EngineStatus.loading);
    await _load(item, startAt: startAt ?? item.progress);
  }

  Future<void> _load(MediaItem item, {Duration startAt = Duration.zero}) async {
    try {
      await controller.setMedia(
        VlcMediaSource(
          uri: item.streamUrl,
          mediaOptions: <String>[':network-caching=${_settings.networkCachingMs}'],
          startPosition: startAt,
        ),
        autoPlay: true,
      );
      await DiagnosticsService.instance.info('VLC direct playback started: ${item.title}');
      _setStatus(EngineStatus.playing);
    } on VlcPlayerException catch (error) {
      await DiagnosticsService.instance.error('VLC source error ${error.code}: ${error.message}');
      _scheduleRetry();
    } catch (error) {
      await DiagnosticsService.instance.error('Playback startup error: $error');
      _scheduleRetry();
    }
  }

  Future<void> togglePause() async {
    if (_status == EngineStatus.playing) {
      await controller.pause();
      _setStatus(EngineStatus.paused);
    } else {
      await controller.play();
      _setStatus(EngineStatus.playing);
    }
  }

  Future<void> seek(Duration position) => controller.seekTo(position);
  Future<void> setVolume(int value) => controller.setVolume(value.clamp(0, 200).toInt());
  Future<void> selectAudio(int trackId) => controller.setAudioTrack(trackId);
  Future<void> selectSubtitle(int trackId) => controller.setSubtitleTrack(trackId);
  Future<void> disableSubtitles() => controller.disableSubtitle();

  Future<void> updateSettings(PlaybackSettings value) async {
    _settings = value;
    await DiagnosticsService.instance.info('Playback settings changed; they apply to new player sessions.');
  }

  void _onVlcEvent() {
    final value = controller.value;
    if (value.error != null) {
      DiagnosticsService.instance.error('VLC runtime failure: ${value.error}');
      _scheduleRetry();
    }
  }

  void _scheduleRetry() {
    if (_isDisposed || _current == null || _status == EngineStatus.retrying) return;
    if (_attempt >= _settings.retryAttempts) {
      _setStatus(EngineStatus.failed);
      return;
    }
    _attempt++;
    _setStatus(EngineStatus.retrying);
    final delay = Duration(seconds: _attempt * 2);
    DiagnosticsService.instance.info('Retrying ${_current!.title} in ${delay.inSeconds}s ($_attempt/${_settings.retryAttempts})');
    _retryTimer = Timer(delay, () => _load(_current!));
  }

  void _setStatus(EngineStatus value) {
    if (_isDisposed) return;
    _status = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _retryTimer?.cancel();
    controller.removeListener(_onVlcEvent);
    controller.dispose();
    super.dispose();
  }
}
