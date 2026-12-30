import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/timer_controller.dart';
import '../../domain/day.dart';
import '../../domain/entry.dart';
import '../../domain/feedback_kind.dart';
import '../../domain/habit.dart';
import '../../domain/habit_history.dart';
import '../../shared/format.dart';
import '../../shared/progress_bar.dart';
import '../today/validate_habit.dart';

/// Saisie précise d'un jour, présent ou passé.
Future<void> showDayEntrySheet(BuildContext context, String habitId, Day day) =>
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          24 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Consumer(
          builder: (context, ref, _) {
            final history = ref.watch(habitProvider(habitId));
            if (history == null) return const SizedBox.shrink();
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    history.habit.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  DayEntryEditor(history: history, day: day),
                ],
              ),
            );
          },
        ),
      ),
    );

class DayEntryEditor extends ConsumerStatefulWidget {
  const DayEntryEditor({required this.history, required this.day, super.key});

  final HabitHistory history;
  final Day day;

  @override
  ConsumerState<DayEntryEditor> createState() => _DayEntryEditorState();
}

class _DayEntryEditorState extends ConsumerState<DayEntryEditor> {
  late final _value = TextEditingController(text: _currentText);
  String? _error;

  Habit get _habit => widget.history.habit;
  DayEntry get _entry => widget.history.entryOn(widget.day);
  String get _currentText => _entry.value == 0
      ? ''
      : _entry.value
            .toStringAsFixed(2)
            .replaceFirst(RegExp(r'\.?0+$'), '')
            .replaceFirst('.', ',');

  @override
  void didUpdateWidget(DayEntryEditor old) {
    super.didUpdateWidget(old);
    // Une saisie en cours n'est remplacée que si la valeur enregistrée change.
    if (old.day != widget.day || old.history.entryOn(old.day) != _entry) {
      _value.text = _currentText;
      _error = null;
    }
  }

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  Future<void> _set(double value) => saveEntry(
    ref,
    widget.history,
    widget.day,
    DayEntry(value: value),
    () => ref
        .read(habitRepositoryProvider)
        .record(_habit.id, widget.day, EntryKind.set, amount: value),
  );

  Future<void> _add(double amount) => saveEntry(
    ref,
    widget.history,
    widget.day,
    DayEntry(
      value: (_entry.value + amount).clamp(0, double.infinity).toDouble(),
    ),
    () => ref
        .read(habitRepositoryProvider)
        .record(_habit.id, widget.day, EntryKind.add, amount: amount),
  );

  Future<void> _setRest(bool rest) async {
    ref.read(feedbackServiceProvider).play(FeedbackKind.increment).ignore();
    await ref
        .read(habitRepositoryProvider)
        .record(
          _habit.id,
          widget.day,
          rest ? EntryKind.rest : EntryKind.unrest,
        );
  }

  void _submit() {
    final text = _value.text.trim();
    final value = text.isEmpty ? 0.0 : parseNumber(text);
    setState(() => _error = value == null ? 'Entre un nombre' : null);
    if (value == null) return;
    FocusScope.of(context).unfocus();
    if (value != _entry.value || _entry.isRest) _set(value);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final done = widget.history.isDone(widget.day);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(capitalize(longDate(widget.day)), style: text.titleMedium),
        const SizedBox(height: 2),
        Text(entryLabel(widget.history, widget.day), style: text.bodyMedium),
        const SizedBox(height: 10),
        ProgressBar(
          progress: widget.history.progressOn(widget.day),
          color: Color(_habit.accentColor),
          height: 8,
        ),
        const SizedBox(height: 16),
        switch (_habit.type) {
          TrackingType.yesNo => FilledButton.icon(
            onPressed: () => _set(done ? 0 : 1),
            icon: Icon(done ? Icons.undo_rounded : Icons.check_rounded),
            label: Text(done ? 'Décocher' : 'Cocher'),
          ),
          TrackingType.counter => _counter(text),
          _ => _valueField(),
        },
        if (_habit.type == TrackingType.duration) ...[
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () async {
              final router = GoRouter.of(context);
              await ref
                  .read(timerProvider.notifier)
                  .start(widget.history, widget.day);
              await router.push(Routes.session(_habit.id));
            },
            icon: const Icon(Icons.timer_outlined),
            label: const Text('Lancer le minuteur'),
          ),
        ],
        const SizedBox(height: 6),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('Jour de repos', style: text.titleMedium),
          subtitle: Text('Ne casse pas la série', style: text.bodySmall),
          value: _entry.isRest,
          onChanged: _setRest,
        ),
      ],
    );
  }

  Widget _counter(TextTheme text) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      IconButton.filledTonal(
        tooltip: 'Retirer ${formatNumber(_habit.step)}',
        onPressed: _entry.value > 0 ? () => _add(-_habit.step) : null,
        icon: const Icon(Icons.remove_rounded),
      ),
      SizedBox(
        width: 140,
        child: Text(
          formatNumber(_entry.value),
          textAlign: TextAlign.center,
          style: text.displayLarge,
        ),
      ),
      IconButton.filled(
        tooltip: 'Ajouter ${formatNumber(_habit.step)}',
        onPressed: () => _add(_habit.step),
        icon: const Icon(Icons.add_rounded),
      ),
    ],
  );

  Widget _valueField() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: TextField(
          controller: _value,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
          decoration: InputDecoration(
            hintText: '0',
            suffixText: _habit.unit,
            errorText: _error,
          ),
        ),
      ),
      const SizedBox(width: 10),
      FilledButton(onPressed: _submit, child: const Text('Enregistrer')),
    ],
  );
}
