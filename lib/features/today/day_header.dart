import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/theme.dart';
import '../../domain/day.dart';
import '../../domain/habit_history.dart';
import '../../domain/score.dart';
import '../../shared/format.dart';
import '../../shared/progress_bar.dart';

/// Date, nombre d'habitudes atteintes et avancement du jour.
class DayHeader extends ConsumerWidget {
  const DayHeader({
    required this.histories,
    required this.day,
    required this.today,
    super.key,
  });

  final List<HabitHistory> histories;
  final Day day;
  final Day today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final counted = histories.where((h) => h.countsOn(day));
    final done = counted.where((h) => h.isDone(day)).length;
    final date = longDate(day);
    final relative = switch (today.differenceInDays(day)) {
      0 => 'Aujourd’hui',
      1 => 'Hier',
      final days => 'Il y a $days jours',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(relative, style: text.bodyMedium),
                  const SizedBox(height: 2),
                  Text(capitalize(date), style: text.headlineMedium),
                ],
              ),
            ),
            if (day != today)
              TextButton(
                onPressed: () =>
                    ref.read(selectedDayProvider.notifier).select(today),
                style: TextButton.styleFrom(
                  backgroundColor: AppColors.greenSoft,
                  minimumSize: const Size(48, 48),
                  textStyle: text.labelLarge,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.control),
                  ),
                ),
                child: const Text('Aujourd’hui'),
              ),
            const SizedBox(width: 8),
            IconButton.filled(
              tooltip: 'Nouvelle habitude',
              onPressed: () => context.push(Routes.newHabit),
              style: IconButton.styleFrom(
                backgroundColor: AppColors.green,
                foregroundColor: AppColors.onGreen,
                fixedSize: const Size(48, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.control),
                ),
              ),
              icon: const Icon(Icons.add_rounded),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _PulsingBar(progress: dayProgress(histories, day) ?? 0),
            ),
            const SizedBox(width: 14),
            Text(
              '$done sur ${counted.length}',
              style: text.labelLarge!.copyWith(color: AppColors.green),
            ),
          ],
        ),
      ],
    );
  }
}

/// Barre du jour, qui gonfle brièvement à chaque validation.
class _PulsingBar extends ConsumerStatefulWidget {
  const _PulsingBar({required this.progress});

  final double progress;

  @override
  ConsumerState<_PulsingBar> createState() => _PulsingBarState();
}

class _PulsingBarState extends ConsumerState<_PulsingBar>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: AppMotion.fast,
  );

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _play() async {
    if (MediaQuery.disableAnimationsOf(context)) return;
    try {
      await _pulse.forward(from: 0).orCancel;
      await _pulse.reverse().orCancel;
    } on TickerCanceled {
      // Une nouvelle validation relance l'animation.
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(pulseProvider, (_, _) => _play());
    return SizedBox(
      height: 16,
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (_, _) => Center(
          child: ProgressBar(
            progress: widget.progress,
            height: 8 + 8 * Curves.easeOut.transform(_pulse.value),
          ),
        ),
      ),
    );
  }
}
