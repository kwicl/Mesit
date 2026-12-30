import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../domain/day.dart';
import '../../domain/habit_history.dart';
import '../../domain/period.dart';
import '../../shared/format.dart';

String _stateLabel(CellState state) => switch (state) {
  CellState.done => 'cochée',
  CellState.partial => 'partielle',
  CellState.rest => 'repos',
  CellState.missed => 'manquée',
  CellState.pending => 'à faire',
  CellState.notPlanned => 'non prévue',
  CellState.future => 'à venir',
};

/// Case d'un jour. L'état se lit par la forme autant que par la couleur.
class TrackCell extends StatelessWidget {
  const TrackCell({
    required this.state,
    required this.color,
    this.progress = 0,
    this.label,
    super.key,
  });

  final CellState state;
  final Color color;
  final double progress;

  /// Numéro du jour, affiché quand la case n'est pas cochée.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall!;
    final number = label == null ? null : Text(label!, style: style);
    final (background, border, child) = switch (state) {
      CellState.done => (
        color,
        color,
        const Icon(Icons.check_rounded, size: 18, color: Colors.white)
            as Widget?,
      ),
      CellState.partial => (AppColors.surface, color, number),
      CellState.rest => (
        AppColors.track,
        AppColors.track,
        const Icon(
          Icons.remove_rounded,
          size: 16,
          color: AppColors.textSecondary,
        ),
      ),
      CellState.missed ||
      CellState.pending => (AppColors.surface, AppColors.cellBorder, number),
      CellState.notPlanned || CellState.future => (
        AppColors.background,
        AppColors.background,
        number == null ? null : Opacity(opacity: 0.6, child: number),
      ),
    };
    return AnimatedContainer(
      duration: AppMotion.of(context, AppMotion.fast),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border, width: 1.5),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (state == CellState.partial)
            Positioned.fill(
              child: FractionallySizedBox(
                alignment: Alignment.bottomCenter,
                heightFactor: progress.clamp(0.15, 0.9),
                child: ColoredBox(color: color.withValues(alpha: 0.3)),
              ),
            ),
          ?child,
        ],
      ),
    );
  }
}

/// Sept cases, une par jour, avec leur initiale.
class WeekGrid extends StatelessWidget {
  const WeekGrid({
    required this.history,
    required this.period,
    required this.today,
    required this.onDay,
    super.key,
  });

  final HabitHistory history;
  final Period period;
  final Day today;
  final ValueChanged<Day> onDay;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final day in period.days)
        Expanded(
          child: Column(
            children: [
              Text(
                shortDay(day)[0].toUpperCase(),
                style: Theme.of(context).textTheme.labelSmall,
              ),
              const SizedBox(height: 4),
              _DayCell(
                history: history,
                day: day,
                today: today,
                onDay: onDay,
                height: 40,
              ),
            ],
          ),
        ),
    ],
  );
}

/// Calendrier du mois, une semaine par ligne.
class MonthGrid extends StatelessWidget {
  const MonthGrid({
    required this.history,
    required this.period,
    required this.today,
    required this.onDay,
    this.selected,
    super.key,
  });

  final HabitHistory history;
  final Period period;
  final Day today;
  final ValueChanged<Day> onDay;
  final Day? selected;

  @override
  Widget build(BuildContext context) {
    final start = period.first.monday;
    final weeks = period.last.differenceInDays(start) ~/ 7 + 1;
    return Column(
      children: [
        Row(
          children: [
            for (final day in Iterable.generate(7, start.addDays))
              Expanded(
                child: Text(
                  shortDay(day)[0].toUpperCase(),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        for (var week = 0; week < weeks; week++)
          Row(
            children: [
              for (final day in Iterable.generate(
                7,
                start.addDays(week * 7).addDays,
              ))
                Expanded(
                  child: day.month != period.anchor.month
                      ? const SizedBox(height: 40)
                      : _DayCell(
                          history: history,
                          day: day,
                          today: today,
                          onDay: onDay,
                          height: 40,
                          selected: day == selected,
                        ),
                ),
            ],
          ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.history,
    required this.day,
    required this.today,
    required this.onDay,
    required this.height,
    this.selected = false,
  });

  final HabitHistory history;
  final Day day;
  final Day today;
  final ValueChanged<Day> onDay;
  final double height;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final state = cellState(history, day, today);
    final onTap = day > today ? null : () => onDay(day);
    return Semantics(
      button: true,
      enabled: onTap != null,
      selected: selected,
      label: '${history.habit.name}, ${longDate(day)}, ${_stateLabel(state)}',
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          height: height,
          width: double.infinity,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: selected ? AppColors.text : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: TrackCell(
            state: state,
            color: Color(history.habit.accentColor),
            progress: history.progressOn(day),
            label: '${day.day}',
          ),
        ),
      ),
    );
  }
}

/// Une ligne par mois, une case par jour. Toucher un mois l'ouvre.
class YearGrid extends StatelessWidget {
  const YearGrid({
    required this.history,
    required this.period,
    required this.today,
    required this.onMonth,
    super.key,
  });

  final HabitHistory history;
  final Period period;
  final Day today;
  final ValueChanged<Period> onMonth;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var month = 1; month <= 12; month++)
        _monthRow(
          context,
          Period(PeriodKind.month, Day(period.anchor.year, month, 1)),
        ),
    ],
  );

  Widget _monthRow(BuildContext context, Period month) {
    final record = TrackRecord.of(history, month, today);
    final text = Theme.of(context).textTheme;
    final future = month.first > today;
    return Semantics(
      button: !future,
      label:
          '${history.habit.name}, ${periodLabel(month)}, '
          '${record.checked} cases cochées',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: future ? null : () => onMonth(month),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            children: [
              SizedBox(
                width: 16,
                child: Text(
                  monthInitial(month.anchor.month),
                  style: text.labelSmall,
                ),
              ),
              Expanded(
                child: CustomPaint(
                  size: const Size.fromHeight(16),
                  painter: _MonthPainter([
                    for (final d in month.days) cellState(history, d, today),
                  ], Color(history.habit.accentColor)),
                ),
              ),
              SizedBox(
                width: 24,
                child: Text(
                  future ? '' : '${record.checked}',
                  textAlign: TextAlign.end,
                  style: text.labelSmall!.copyWith(color: AppColors.text),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MonthPainter extends CustomPainter {
  const _MonthPainter(this.states, this.color);

  final List<CellState> states;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final step = size.width / 31;
    final side = (step - 1.5).clamp(1.0, size.height);
    for (final (index, state) in states.indexed) {
      final rect = Rect.fromLTWH(
        index * step,
        (size.height - side) / 2,
        side,
        side,
      );
      final shape = RRect.fromRectAndRadius(rect, Radius.circular(side / 4));
      final fill = switch (state) {
        CellState.done => color,
        CellState.partial => color.withValues(alpha: 0.38),
        CellState.rest => AppColors.track,
        _ => null,
      };
      if (fill != null) {
        canvas.drawRRect(shape, Paint()..color = fill);
      } else if (state == CellState.missed || state == CellState.pending) {
        canvas.drawRRect(
          shape.deflate(0.5),
          Paint()
            ..style = PaintingStyle.stroke
            ..color = AppColors.cellBorder,
        );
      } else {
        canvas.drawCircle(
          rect.center,
          side / 8,
          Paint()..color = AppColors.cellBorder,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_MonthPainter old) => true;
}

/// Légende des cases.
class TrackLegend extends StatelessWidget {
  const TrackLegend({super.key});

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 16,
    runSpacing: 8,
    children: [
      for (final (state, label) in const [
        (CellState.done, 'Cochée'),
        (CellState.partial, 'Partielle'),
        (CellState.rest, 'Repos'),
        (CellState.missed, 'Manquée'),
      ])
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: 22,
              child: TrackCell(
                state: state,
                color: AppColors.green,
                progress: 0.5,
              ),
            ),
            const SizedBox(width: 6),
            Text(label, style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
    ],
  );
}
