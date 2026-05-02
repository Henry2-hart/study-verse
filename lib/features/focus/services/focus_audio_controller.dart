import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../../../core/services/notification_service.dart';

class FocusAudioController extends ChangeNotifier {
  FocusAudioController._() {
    NotificationService.registerFocusAudioActionHandler(
      _handleNotificationAction,
    );
  }

  static final FocusAudioController instance = FocusAudioController._();

  final AudioPlayer _player = AudioPlayer();

  bool _initialized = false;
  bool _showNotification = false;
  String? _currentTrackLabel;

  bool get isPlaying => _player.playing;
  String? get currentTrackLabel => _currentTrackLabel;
  bool get hasSelectedTrack =>
      _currentTrackLabel != null && _currentTrackLabel!.trim().isNotEmpty;

  Future<void> init() async {
    if (_initialized) {
      return;
    }

    _initialized = true;
    await _player.setLoopMode(LoopMode.one);

    _player.playerStateStream.listen((_) {
      notifyListeners();
      unawaited(_syncNotification());
    });
  }

  Future<void> playAsset({
    required String assetPath,
    required String label,
  }) async {
    await init();
    await _player.setAsset(assetPath);
    _currentTrackLabel = label;
    _showNotification = true;
    await _player.play();
    notifyListeners();
    await _syncNotification();
  }

  Future<void> playFile({
    required String filePath,
    required String label,
  }) async {
    await init();
    await _player.setFilePath(filePath);
    _currentTrackLabel = label;
    _showNotification = true;
    await _player.play();
    notifyListeners();
    await _syncNotification();
  }

  Future<void> togglePlayback() async {
    if (!hasSelectedTrack) {
      return;
    }

    await init();
    if (_player.playing) {
      await _player.pause();
    } else {
      _showNotification = true;
      await _player.play();
    }

    notifyListeners();
    await _syncNotification();
  }

  Future<void> stop() async {
    if (!hasSelectedTrack) {
      return;
    }

    await _player.pause();
    await _player.seek(Duration.zero);
    _showNotification = false;
    notifyListeners();
    await _syncNotification();
  }

  Future<void> disposePlayer() async {
    await _player.dispose();
    super.dispose();
  }

  Future<void> _syncNotification() async {
    if (!hasSelectedTrack || !_showNotification) {
      await NotificationService.hideFocusAudioControls();
      return;
    }

    await NotificationService.showFocusAudioControls(
      trackLabel: _currentTrackLabel!,
      isPlaying: _player.playing,
    );
  }

  Future<void> _handleNotificationAction(String actionId) async {
    switch (actionId) {
      case NotificationService.focusAudioToggleActionId:
        await togglePlayback();
        break;
      case NotificationService.focusAudioStopActionId:
        await stop();
        break;
    }
  }
}
