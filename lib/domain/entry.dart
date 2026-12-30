enum EntryKind { add, set, rest, unrest }

/// Saisie immuable. L'état d'un jour est le résultat de toutes ses saisies.
///
/// Deux appareils (ou un widget) peuvent donc ajouter +1 hors ligne : la fusion
/// garde les deux ajouts, et l'identifiant unique empêche les doublons.
class EntryEvent {
  const EntryEvent({
    required this.id,
    required this.kind,
    required this.at,
    this.amount = 0,
  });

  final String id;
  final EntryKind kind;
  final double amount;

  /// Millisecondes UTC.
  final int at;
}

class DayEntry {
  const DayEntry({this.value = 0, this.isRest = false});

  factory DayEntry.fold(Iterable<EntryEvent> events) {
    final unique = {for (final e in events) e.id: e}.values.toList()
      ..sort((a, b) {
        final byTime = a.at.compareTo(b.at);
        return byTime != 0 ? byTime : a.id.compareTo(b.id);
      });
    var value = 0.0;
    var isRest = false;
    for (final event in unique) {
      switch (event.kind) {
        case EntryKind.add:
          value = (value + event.amount).clamp(0, double.infinity);
          isRest = false;
        case EntryKind.set:
          value = event.amount.clamp(0, double.infinity);
          isRest = false;
        case EntryKind.rest:
          isRest = true;
        case EntryKind.unrest:
          isRest = false;
      }
    }
    return DayEntry(value: value, isRest: isRest);
  }

  static const empty = DayEntry();

  final double value;
  final bool isRest;

  double progress(double target) =>
      target <= 0 ? (value > 0 ? 1 : 0) : (value / target).clamp(0, 1);

  @override
  bool operator ==(Object other) =>
      other is DayEntry && other.value == value && other.isRest == isRest;

  @override
  int get hashCode => Object.hash(value, isRest);
}
