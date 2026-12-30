import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/theme.dart';
import '../../app/timer_controller.dart';
import '../../domain/feedback_kind.dart';
import '../../domain/habit_history.dart';
import '../../domain/running_timer.dart';
import '../../shared/format.dart';
import '../../shared/habit_photo.dart';
import '../../shared/page_scaffold.dart';
import '../../shared/panel.dart';

/// Minuteur plein écran. Quitter l'écran ne l'arrête pas.
class SessionScreen extends ConsumerStatefulWidget {
  const SessionScreen({required this.habitId, super.key});

  final String habitId;

  @override
  ConsumerState<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends ConsumerState<SessionScreen> {
  late final Timer _ticker = Timer.periodic(
    const Duration(milliseconds: 250),
    (_) => _tick(),
  );

  /// Vrai si la cible était déjà dépassée : le son de fin ne se répète pas.
  bool? _over;

  @override
  void initState() {
    super.initState();
    _ticker;
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  void _tick() {
    final timer = ref.read(timerProvider).value;
    final history = ref.read(habitProvider(widget.habitId));
    if (timer == null || history == null) return;
    final over =
        remaining(history, timer, ref.read(clockProvider)()) <= Duration.zero;
    if (over && _over == false) {
      ref.read(feedbackServiceProvider).play(FeedbackKind.timer).ignore();
    }
    setState(() => _over = over);
  }

  Future<void> _finish(HabitHistory history) async {
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final minutes = await ref.read(timerProvider.notifier).finish();
    if (minutes > 0) {
      ref.read(feedbackServiceProvider).play(FeedbackKind.validate).ignore();
      ref.read(pulseProvider.notifier).pulse();
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          minutes > 0
              ? '${history.habit.name} : +${formatNumber(minutes)} min'
              : 'Moins de 5 secondes : rien n’est enregistré',
        ),
      ),
    );
    router.leave();
  }

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(habitProvider(widget.habitId));
    final timer = ref.watch(timerProvider).value;
    if (history == null || timer == null || timer.habitId != widget.habitId) {
      return const PageScaffold(title: 'Minuteur', children: []);
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            HabitPhoto(habit: history.habit),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconButton(
                      tooltip: 'Réduire, le minuteur continue',
                      onPressed: GoRouter.of(context).leave,
                      icon: const Icon(Icons.keyboard_arrow_down_rounded),
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.surface,
                        fixedSize: const Size.square(48),
                      ),
                    ),
                    const Spacer(),
                    Flexible(
                      flex: 0,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 480),
                          child: _controls(history, timer),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _controls(HabitHistory history, RunningTimer timer) {
    final text = Theme.of(context).textTheme;
    final left = remaining(history, timer, ref.read(clockProvider)());
    final target = history.habit.ruleOn(timer.day).target;
    final progress = 1 - left.inMilliseconds / (target * 60000);
    final notifier = ref.read(timerProvider.notifier);
    return Panel(
      padding: const EdgeInsets.all(22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(history.habit.name, style: text.titleLarge),
          Text(
            timer.isPaused
                ? 'En pause'
                : left.isNegative
                ? 'Cible atteinte, temps en plus'
                : 'Temps restant',
            style: text.bodyMedium,
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '${left.isNegative ? '+' : ''}${formatClock(left)}',
              style: text.displayLarge!.copyWith(
                fontSize: 76,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 44,
            child: CustomPaint(
              painter: _DotsPainter(
                progress.clamp(0, 1),
                Color(history.habit.accentColor),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => timer.isPaused
                      ? notifier.resume(history)
                      : notifier.pause(),
                  icon: Icon(
                    timer.isPaused
                        ? Icons.play_arrow_rounded
                        : Icons.pause_rounded,
                  ),
                  label: Text(timer.isPaused ? 'Reprendre' : 'Pause'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: () => _finish(history),
                  child: const Text('Terminer'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Progression en points : trois rangées qui se remplissent de gauche à droite.
class _DotsPainter extends CustomPainter {
  const _DotsPainter(this.progress, this.color);

  static const _columns = 24;
  static const _rows = 3;

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final filled = (progress * _columns * _rows).floor();
    final dx = size.width / _columns;
    final dy = size.height / _rows;
    for (var i = 0; i < _columns * _rows; i++) {
      canvas.drawCircle(
        Offset((i ~/ _rows + 0.5) * dx, (i % _rows + 0.5) * dy),
        4,
        Paint()..color = i < filled ? color : AppColors.track,
      );
    }
  }

  @override
  bool shouldRepaint(_DotsPainter old) =>
      old.progress != progress || old.color != color;
}
