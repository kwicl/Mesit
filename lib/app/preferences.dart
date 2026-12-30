import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/settings_repository.dart';
import 'providers.dart';

class Preferences {
  const Preferences({
    this.sounds = true,
    this.volume = 0.6,
    this.haptics = true,
  });

  final bool sounds;

  /// De 0 à 1.
  final double volume;
  final bool haptics;

  Preferences copyWith({bool? sounds, double? volume, bool? haptics}) =>
      Preferences(
        sounds: sounds ?? this.sounds,
        volume: volume ?? this.volume,
        haptics: haptics ?? this.haptics,
      );
}

final preferencesProvider = NotifierProvider<PreferencesNotifier, Preferences>(
  PreferencesNotifier.new,
);

class PreferencesNotifier extends Notifier<Preferences> {
  static const _sounds = 'sounds';
  static const _volume = 'volume';
  static const _haptics = 'haptics';

  SettingsRepository get _settings => ref.read(settingsRepositoryProvider);

  @override
  Preferences build() {
    _load();
    return const Preferences();
  }

  Future<void> _load() async {
    final sounds = await _settings.read(_sounds);
    final volume = await _settings.read(_volume);
    final haptics = await _settings.read(_haptics);
    if (!ref.mounted) return;
    state = Preferences(
      sounds: sounds != 'false',
      volume: double.tryParse(volume ?? '') ?? state.volume,
      haptics: haptics != 'false',
    );
  }

  Future<void> save(Preferences preferences) async {
    state = preferences;
    await _settings.write(_sounds, '${preferences.sounds}');
    await _settings.write(_volume, '${preferences.volume}');
    await _settings.write(_haptics, '${preferences.haptics}');
  }
}
