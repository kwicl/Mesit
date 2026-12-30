import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../domain/day.dart';
import '../../shared/format.dart';
import '../../shared/progress_bar.dart';

/// Semaine du lundi au dimanche. Glisser ou les flèches changent de semaine.
class WeekStrip extends StatelessWidget {
  const WeekStrip({
    required this.selected,
    required this.today,
    required this.progressOf,
    required this.onSelect,
    super.key,
  });

  final Day selected;
  final Day today;
  final double Function(Day day) progressOf;
  final ValueChanged<Day> onSelect;

  bool get _hasNext => selected.monday.addDays(7) <= today;

  void _moveWeek(int weeks) {
    final target = selected.addDays(7 * weeks);
    onSelect(target > today ? today : target);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onHorizontalDragEnd: (details) {
      final velocity = details.primaryVelocity ?? 0;
      if (velocity > 100) _moveWeek(-1);
      if (velocity < -100 && _hasNext) _moveWeek(1);
    },
    child: Row(
      children: [
        _arrow(Icons.chevron_left_rounded, 'Semaine précédente', () {
          _moveWeek(-1);
        }),
        for (final day in Iterable.generate(7, selected.monday.addDays))
          Expanded(
            child: _DayCell(
              day: day,
              selected: day == selected,
              enabled: day <= today,
              progress: progressOf(day),
              onTap: () => onSelect(day),
            ),
          ),
        _arrow(
          Icons.chevron_right_rounded,
          'Semaine suivante',
          _hasNext ? () => _moveWeek(1) : null,
        ),
      ],
    ),
  );

  Widget _arrow(IconData icon, String label, VoidCallback? onPressed) =>
      IconButton(
        tooltip: label,
        onPressed: onPressed,
        icon: Icon(icon),
        color: AppColors.textSecondary,
        padding: EdgeInsets.zero,
        style: IconButton.styleFrom(
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          minimumSize: const Size(28, 48),
          fixedSize: const Size(28, 48),
        ),
      );
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.selected,
    required this.enabled,
    required this.progress,
    required this.onTap,
  });

  final Day day;
  final bool selected;
  final bool enabled;
  final double progress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      label: '${longDate(day)}, ${(progress * 100).round()} %',
      excludeSemantics: true,
      onTap: enabled ? onTap : null,
      child: Opacity(
        opacity: enabled ? 1 : 0.45,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Material(
            color: selected ? AppColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.control),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: enabled ? onTap : null,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 9, 6, 10),
                child: Column(
                  children: [
                    Text(
                      shortDay(day)[0].toUpperCase(),
                      style: text.labelSmall,
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${day.day}',
                        style: text.titleMedium!.copyWith(
                          color: selected ? AppColors.green : AppColors.text,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ProgressBar(progress: progress, height: 4),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
