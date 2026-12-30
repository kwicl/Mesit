import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../domain/day.dart';
import '../../domain/habit_history.dart';
import '../../domain/score.dart';
import 'day_header.dart';
import 'day_summary.dart';
import 'featured_habit.dart';
import 'habit_tile.dart';
import 'timer_banner.dart';
import 'week_strip.dart';

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(historiesProvider)) {
        AsyncValue(:final value?) => _TodayContent(histories: value),
        AsyncValue(error: _?) => Center(
          child: Text(
            'Impossible de lire tes habitudes. Relance l’application.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      };
}

class _TodayContent extends ConsumerWidget {
  const _TodayContent({required this.histories});

  final List<HabitHistory> histories;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (histories.isEmpty) return const _NoHabit();
    final today = ref.watch(todayProvider);
    final day = ref.watch(selectedDayProvider);
    final planned = histories.where((h) => h.isPlanned(day)).toList();
    final featured = planned
        .where((h) => !h.isDone(day) && !h.entryOn(day).isRest)
        .where((h) {
          final rule = h.habit.ruleOn(day);
          return !rule.isWeekly || h.doneInWeek(day) < rule.timesPerWeek;
        })
        .firstOrNull;

    final header = DayHeader(histories: histories, day: day, today: today);
    final strip = WeekStrip(
      selected: day,
      today: today,
      progressOf: (d) => d > today ? 0 : dayProgress(histories, d) ?? 0,
      onSelect: ref.read(selectedDayProvider.notifier).select,
    );
    final summary = DaySummary(histories: histories, day: day, today: today);
    FeaturedHabit hero(double photoHeight) => FeaturedHabit(
      history: featured,
      day: day,
      today: today,
      photoHeight: photoHeight,
    );
    _TileGrid tiles(int columns) => _TileGrid(
      // L'habitude mise en avant n'est pas répétée dans la grille.
      histories: planned.where((h) => h != featured).toList(),
      day: day,
      today: today,
      columns: columns,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final wide = width >= 660;
        final padding = wide ? 32.0 : 16.0;
        return SafeArea(
          bottom: false,
          child: ListView(
            padding: EdgeInsets.fromLTRB(padding, 20, padding, 32),
            children: wide
                ? [
                    Row(
                      children: [
                        Expanded(child: header),
                        const SizedBox(width: 32),
                        Expanded(child: strip),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const TimerBanner(),
                              hero(width >= 1000 ? 260 : 200),
                              const SizedBox(height: 12),
                              summary,
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              tiles(width >= 1500 ? 3 : 2),
                              const SizedBox(height: 12),
                              const _AddHabitButton(),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ]
                : [
                    header,
                    const SizedBox(height: 12),
                    strip,
                    const SizedBox(height: 14),
                    const TimerBanner(),
                    hero(150),
                    const SizedBox(height: 12),
                    tiles(2),
                    const SizedBox(height: 12),
                    const _AddHabitButton(),
                    const SizedBox(height: 12),
                    summary,
                  ],
          ),
        );
      },
    );
  }
}

class _AddHabitButton extends StatelessWidget {
  const _AddHabitButton();

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: () => context.push(Routes.newHabit),
    icon: const Icon(Icons.add_rounded),
    label: const Text('Nouvelle habitude'),
  );
}

class _NoHabit extends StatelessWidget {
  const _NoHabit();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Commence par une habitude', style: text.headlineMedium),
              const SizedBox(height: 8),
              Text(
                'Choisis-en une facile à tenir. Tu pourras en ajouter ensuite.',
                style: text.bodyMedium,
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => context.push(Routes.newHabit),
                child: const Text('Créer une habitude'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TileGrid extends StatelessWidget {
  const _TileGrid({
    required this.histories,
    required this.day,
    required this.today,
    required this.columns,
  });

  final List<HabitHistory> histories;
  final Day day;
  final Day today;
  final int columns;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var row = 0; row < histories.length; row += columns)
        Padding(
          padding: EdgeInsets.only(top: row == 0 ? 0 : 12),
          // Les tuiles d'une rangée ont la même hauteur, même texte agrandi.
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = row; i < row + columns; i++) ...[
                  if (i > row) const SizedBox(width: 12),
                  Expanded(
                    child: i < histories.length
                        ? HabitTile(
                            key: ValueKey(histories[i].habit.id),
                            history: histories[i],
                            day: day,
                            today: today,
                          )
                        : const SizedBox(),
                  ),
                ],
              ],
            ),
          ),
        ),
    ],
  );
}
