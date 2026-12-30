import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/theme.dart';
import '../../app/timer_controller.dart';
import '../../shared/panel.dart';

/// Rappelle qu'un minuteur tourne et y ramène.
class TimerBanner extends ConsumerWidget {
  const TimerBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timer = ref.watch(timerProvider).value;
    final history = timer == null
        ? null
        : ref.watch(habitProvider(timer.habitId));
    if (timer == null || history == null) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Panel(
        onTap: () => context.push(Routes.session(timer.habitId)),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.timer_outlined, color: AppColors.green),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '${timer.isPaused ? 'En pause' : 'Minuteur en cours'} : '
                '${history.habit.name}',
                style: text.titleMedium,
              ),
            ),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    );
  }
}
