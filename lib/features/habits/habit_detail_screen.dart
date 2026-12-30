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
import '../../shared/page_scaffold.dart';
import '../../shared/panel.dart';
import '../tracking/period_navigator.dart';
import '../tracking/track_grids.dart';
import 'day_entry_editor.dart';

class HabitDetailScreen extends ConsumerStatefulWidget {
  const HabitDetailScreen({required this.habitId, super.key});

  final String habitId;

  @override
  ConsumerState<HabitDetailScreen> createState() => _HabitDetailScreenState();
}

class _HabitDetailScreenState extends ConsumerState<HabitDetailScreen> {
  late Day _day = ref.read(selectedDayProvider);
  late Period _month = Period(PeriodKind.month, _day);

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(habitProvider(widget.habitId));
    final today = ref.watch(todayProvider);
    if (history == null) {
      return const PageScaffold(title: 'Habitude', children: []);
    }
    final text = Theme.of(context).textTheme;
    final habit = history.habit;
    final streak = history.streak(today);
    final rule = habit.ruleOn(today);
    return PageScaffold(
      title: habit.name,
      actions: [
        IconButton(
          tooltip: 'Modifier',
          onPressed: () => context.push(Routes.editHabit(habit.id)),
          icon: const Icon(Icons.edit_rounded),
        ),
        _HabitMenu(history: history),
      ],
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.tile),
          child: SizedBox(height: 200, child: HabitPhoto(habit: habit)),
        ),
        const SizedBox(height: 12),
        Panel(
          child: Row(
            children: [
              _Fact(label: 'Série', value: streakLabel(streak)),
              _Fact(label: 'Record', value: bestStreakLabel(streak)),
              _Fact(label: habit.category, value: frequencyLabel(rule)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Panel(
          child: DayEntryEditor(history: history, day: _day),
        ),
        const SizedBox(height: 12),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PeriodNavigator(
                period: _month,
                today: today,
                onChanged: (period) => setState(() => _month = period),
              ),
              const SizedBox(height: 10),
              MonthGrid(
                history: history,
                period: _month,
                today: today,
                selected: _day,
                onDay: (day) => setState(() => _day = day),
              ),
            ],
          ),
        ),
        if (habit.note.isNotEmpty) ...[
          const SizedBox(height: 12),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Note', style: text.titleMedium),
                const SizedBox(height: 4),
                Text(habit.note, style: text.bodyLarge),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: text.labelSmall),
          const SizedBox(height: 2),
          Text(value, style: text.titleMedium),
        ],
      ),
    );
  }
}

enum _MenuAction { archive, delete }

class _HabitMenu extends ConsumerWidget {
  const _HabitMenu({required this.history});

  final HabitHistory history;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      PopupMenuButton<_MenuAction>(
        tooltip: 'Plus d’actions',
        onSelected: (action) async {
          final repository = ref.read(habitRepositoryProvider);
          final router = GoRouter.of(context);
          final habit = history.habit;
          switch (action) {
            case _MenuAction.archive:
              await repository.setArchived(habit.id, true);
              router.leave();
            case _MenuAction.delete:
              if (!await confirmDeletion(context, habit.name)) return;
              await repository.deleteHabit(habit.id);
              router.leave();
          }
        },
        itemBuilder: (_) => const [
          PopupMenuItem(value: _MenuAction.archive, child: Text('Archiver')),
          PopupMenuItem(value: _MenuAction.delete, child: Text('Supprimer')),
        ],
      );
}

Future<bool> confirmDeletion(BuildContext context, String name) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Supprimer « $name » ?'),
        content: const Text(
          'L’habitude et son historique disparaîtront de l’app. '
          'Pour les garder, archive-la plutôt.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Garder'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    ) ??
    false;
