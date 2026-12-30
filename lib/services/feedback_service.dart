import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../app/preferences.dart';
import '../domain/feedback_kind.dart';

/// Sons courts et vibrations.
class FeedbackService {
  FeedbackService(this._preferences);

  final Preferences Function() _preferences;
  final _players = <FeedbackKind, AudioPlayer>{};

  Future<void> play(FeedbackKind kind) async {
    final preferences = _preferences();
    if (preferences.haptics) await _vibrate(kind);
    if (!preferences.sounds || preferences.volume == 0) return;
    try {
      final player = _players[kind] ??= await _createPlayer(kind);
      await player.stop();
      await player.setVolume(preferences.volume);
      await player.resume();
    } on Exception catch (error) {
      // Un son manquant ne doit jamais bloquer une saisie.
      debugPrint('Son $kind non joué : $error');
    }
  }

  Future<void> _vibrate(FeedbackKind kind) => switch (kind) {
    FeedbackKind.increment ||
    FeedbackKind.undo => HapticFeedback.selectionClick(),
    FeedbackKind.validate => HapticFeedback.lightImpact(),
    _ => HapticFeedback.mediumImpact(),
  };

  Future<AudioPlayer> _createPlayer(FeedbackKind kind) async {
    final player = AudioPlayer();
    // Catégorie « ambient » sur iPhone : le mode silencieux coupe le son.
    await player.setAudioContext(
      AudioContextConfig(respectSilence: true).build(),
    );
    await player.setReleaseMode(ReleaseMode.stop);
    await player.setSource(AssetSource('sounds/${kind.name}.wav'));
    return player;
  }

  void dispose() {
    for (final player in _players.values) {
      player.dispose();
    }
  }
}
