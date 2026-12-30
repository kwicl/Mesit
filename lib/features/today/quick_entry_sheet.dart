import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/theme.dart';
import '../../domain/day.dart';
import '../../domain/habit_history.dart';
import '../../shared/format.dart';
import '../../shared/habit_photo.dart';
import '../../shared/panel.dart';
import '../../shared/progress_bar.dart';
import 'validate_button.dart';

/// Saisie rapide pour aujourd'hui, depuis n'importe quel écran.
Future<void> showQuickEntrySheet(BuildContext context) => showModalBottomSheet(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  // Un messager propre au panneau garde « Rétablir » visible et cliquable.
  builder: (_) => const ScaffoldMessenger(child: _QuickEntrySheet()),
);

class _QuickEntrySheet extends ConsumerWidget {
  const _QuickEntrySheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    final histories = ref.watch(historiesProvider).value ?? const [];
    final planned = histories.where((h) => h.isPlanned(today)).toList();
    return FractionallySizedBox(
      heightFactor: 0.75,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
          itemCount: planned.length + 1,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) => index == 0
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'Saisie rapide',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      TextButton.icon(
                        onPressed: () {
                          final router = GoRouter.of(context);
                          Navigator.of(context).pop();
                          router.push(Routes.newHabit);
                        },
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Nouvelle habitude'),
                      ),
                    ],
                  ),
                )
              : _QuickRow(history: planned[index - 1], today: today),
        ),
      ),
    );
  }
}

class _QuickRow extends StatelessWidget {
  const _QuickRow({required this.history, required this.today});

  final HabitHistory history;
  final Day today;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Panel(
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.plate),
            child: SizedBox.square(
              dimension: 60,
              child: HabitPhoto(habit: history.habit),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  history.habit.name,
                  style: text.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(entryLabel(history, today), style: text.bodySmall),
                const SizedBox(height: 6),
                ProgressBar(progress: history.progressOn(today)),
              ],
            ),
          ),
          const SizedBox(width: 6),
          ValidateButton(history: history, day: today),
        ],
      ),
    );
  }
}
