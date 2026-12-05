import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import '../data/settings.dart';

class AudioService {
  final SettingsStore settings;
  AudioPlayer? _player;

  AudioService(this.settings);

  Future<void> play(String assetPath) async {
    if (!settings.soundEnabled) return;
    try {
      final player = _player ??= AudioPlayer();
      await player.stop();
      await player.play(AssetSource(assetPath));
    } catch (_) {
      // Ignore audio errors on headless/test platforms.
    }
  }

  void hapticLight() {
    if (settings.hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
  }

  void hapticMedium() {
    if (settings.hapticsEnabled) {
      HapticFeedback.mediumImpact();
    }
  }

  void dispose() {
    _player?.dispose();
  }
}
