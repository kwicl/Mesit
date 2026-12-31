import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/preferences.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/sync_controller.dart';
import '../../domain/feedback_kind.dart';
import '../../shared/panel.dart';
import 'account_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final preferences = ref.watch(preferencesProvider);
    final notifier = ref.read(preferencesProvider.notifier);
    final mobile =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.android);
    void preview() =>
        ref.read(feedbackServiceProvider).play(FeedbackKind.validate).ignore();
    return SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
            children: [
              Text('Réglages', style: text.headlineMedium),
              const SizedBox(height: 16),
              _LinkPanel(
                title: 'Mes habitudes',
                subtitle: 'Ordre et archives',
                onTap: () => context.push(Routes.manageHabits),
              ),
              if (ref.watch(cloudProvider) != null) ...[
                const SizedBox(height: 12),
                _LinkPanel(
                  title: 'Compte',
                  subtitle: syncLabel(ref.watch(syncProvider)),
                  onTap: () => context.push(Routes.account),
                ),
              ],
              const SizedBox(height: 12),
              Panel(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  children: [
                    SwitchListTile(
                      title: Text('Sons', style: text.titleMedium),
                      value: preferences.sounds,
                      onChanged: (value) async {
                        await notifier.save(
                          preferences.copyWith(sounds: value),
                        );
                        if (value) preview();
                      },
                    ),
                    ListTile(
                      enabled: preferences.sounds,
                      title: Text('Volume', style: text.titleMedium),
                      subtitle: Slider(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        value: preferences.volume,
                        divisions: 10,
                        label: '${(preferences.volume * 100).round()} %',
                        onChanged: preferences.sounds
                            ? (value) => notifier.save(
                                preferences.copyWith(volume: value),
                              )
                            : null,
                        onChangeEnd: (_) => preview(),
                      ),
                    ),
                    if (mobile)
                      SwitchListTile(
                        title: Text('Vibrations', style: text.titleMedium),
                        value: preferences.haptics,
                        onChanged: (value) async {
                          await notifier.save(
                            preferences.copyWith(haptics: value),
                          );
                          if (value) preview();
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LinkPanel extends StatelessWidget {
  const _LinkPanel({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Panel(
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: text.titleMedium),
                Text(subtitle, style: text.bodySmall),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }
}
