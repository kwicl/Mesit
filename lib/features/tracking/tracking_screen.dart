import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/theme.dart';
import '../../domain/day.dart';
import '../../domain/habit_history.dart';
import '../../domain/period.dart';
import '../../shared/format.dart';
import '../../shared/habit_photo.dart';
import '../../shared/panel.dart';
import '../../shared/progress_bar.dart';
import '../habits/day_entry_editor.dart';
import 'period_navigator.dart';
import 'track_grids.dart';

/// Cases cochées par semaine, mois ou année, groupées par catégorie.
class TrackingScreen extends ConsumerStatefulWidget {
  const TrackingScreen({super.key});

  @override
  ConsumerState<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends ConsumerState<TrackingScreen> {
  PeriodKind _kind = PeriodKind.week;

  /// Null : la période en cours, qui suit le changement de jour.
  Day? _anchor;
  String? _category;

  void _show(Period period) => setState(() {
    _kind = period.kind;
    _anchor = period.anchor;
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final today = ref.watch(todayProvider);
    final histories = ref.watch(historiesProvider).value ?? const [];
    final period = Period(_kind, _anchor ?? today);
    final categories = <String, List<HabitHistory>>{};
    for (final history in histories) {
      (categories[history.habit.category] ??= []).add(history);
    }
    final filter = categories.containsKey(_category) ? _category : null;

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 660;
        final padding = wide ? 32.0 : 16.0;
        final columns = switch (constraints.maxWidth) {
          >= 1100 => 3,
          >= 660 => 2,
          _ => 1,
        };
        return SafeArea(
          bottom: false,
          child: ListView(
            padding: EdgeInsets.fromLTRB(padding, 20, padding, 32),
            children: [
              Text('Suivi', style: text.headlineMedium),
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SegmentedButton<PeriodKind>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(
                            value: PeriodKind.week,
                            label: Text('Semaine'),
                          ),
                          ButtonSegment(
                            value: PeriodKind.month,
                            label: Text('Mois'),
                          ),
                          ButtonSegment(
                            value: PeriodKind.year,
                            label: Text('Année'),
                          ),
                        ],
                        selected: {_kind},
                        onSelectionChanged: (kinds) =>
                            setState(() => _kind = kinds.first),
                      ),
                      const SizedBox(height: 6),
                      PeriodNavigator(
                        period: period,
                        today: today,
                        onChanged: _show,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              if (categories.length > 1)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Toutes'),
                      selected: filter == null,
                      onSelected: (_) => setState(() => _category = null),
                    ),
                    for (final category in categories.keys)
                      ChoiceChip(
                        label: Text(category),
                        selected: filter == category,
                        onSelected: (_) => setState(() => _category = category),
                      ),
                  ],
                ),
              const SizedBox(height: 16),
              const TrackLegend(),
              if (histories.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 32),
                  child: Text(
                    'Tes cases apparaîtront ici dès ta première habitude.',
                    style: text.bodyMedium,
                  ),
                ),
              for (final MapEntry(:key, :value) in categories.entries)
                if (filter == null || filter == key)
                  _CategorySection(
                    name: key,
                    histories: value,
                    period: period,
                    today: today,
                    columns: columns,
                    onMonth: _show,
                  ),
            ],
          ),
        );
      },
    );
  }
}

class _CategorySection extends StatelessWidget {
  const _CategorySection({
    required this.name,
    required this.histories,
    required this.period,
    required this.today,
    required this.columns,
    required this.onMonth,
  });

  final String name;
  final List<HabitHistory> histories;
  final Period period;
  final Day today;
  final int columns;
  final ValueChanged<Period> onMonth;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final records = [
      for (final history in histories) TrackRecord.of(history, period, today),
    ];
    final total = TrackRecord.sum(records);
    const gap = 12.0;
    return Padding(
      padding: const EdgeInsets.only(top: 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(name, style: text.titleLarge)),
              Text(
                [
                  '${total.checked} ${total.checked > 1 ? 'cochées' : 'cochée'}',
                  if (total.rate case final rate?) '${(rate * 100).round()} %',
                ].join(' · '),
                style: text.labelLarge!.copyWith(color: AppColors.green),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ProgressBar(progress: total.rate ?? 0, height: 6),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) => Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final (index, history) in histories.indexed)
                  SizedBox(
                    width:
                        (constraints.maxWidth - gap * (columns - 1)) / columns,
                    child: _HabitTrack(
                      history: history,
                      record: records[index],
                      period: period,
                      today: today,
                      onMonth: onMonth,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HabitTrack extends StatelessWidget {
  const _HabitTrack({
    required this.history,
    required this.record,
    required this.period,
    required this.today,
    required this.onMonth,
  });

  final HabitHistory history;
  final TrackRecord record;
  final Period period;
  final Day today;
  final ValueChanged<Period> onMonth;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final habit = history.habit;
    void onDay(Day day) => showDayEntrySheet(context, habit.id, day);
    return Panel(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(AppRadius.plate),
            onTap: () => context.push(Routes.habit(habit.id)),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox.square(
                    dimension: 44,
                    child: HabitPhoto(habit: habit),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        habit.name,
                        style: text.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Record : ${bestStreakLabel(history.streak(today))}',
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${record.checked} / ${record.expected}',
                  semanticsLabel:
                      '${record.checked} cochées sur ${record.expected}',
                  style: text.titleMedium,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          switch (period.kind) {
            PeriodKind.week => WeekGrid(
              history: history,
              period: period,
              today: today,
              onDay: onDay,
            ),
            PeriodKind.month => MonthGrid(
              history: history,
              period: period,
              today: today,
              onDay: onDay,
            ),
            PeriodKind.year => YearGrid(
              history: history,
              period: period,
              today: today,
              onMonth: onMonth,
            ),
          },
        ],
      ),
    );
  }
}
