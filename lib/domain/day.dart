/// Jour du calendrier, sans heure ni fuseau.
///
/// Une saisie garde le jour vécu par l'utilisateur : voyager ou changer
/// d'heure ne la déplace jamais.
class Day implements Comparable<Day> {
  Day(int year, int month, int day) : _utc = DateTime.utc(year, month, day);

  /// Jour vécu à l'instant [instant] avec le décalage [utcOffset].
  factory Day.fromInstant(DateTime instant, Duration utcOffset) {
    final wall = instant.toUtc().add(utcOffset);
    return Day(wall.year, wall.month, wall.day);
  }

  /// Jour local de l'appareil.
  factory Day.of(DateTime now) => Day.fromInstant(now, now.timeZoneOffset);

  factory Day.parse(String iso) {
    final parts = iso.split('-').map(int.parse).toList();
    return Day(parts[0], parts[1], parts[2]);
  }

  // Le calcul en UTC évite les jours de 23 h ou 25 h du changement d'heure.
  final DateTime _utc;

  int get year => _utc.year;
  int get month => _utc.month;
  int get day => _utc.day;

  /// 1 = lundi, 7 = dimanche.
  int get weekday => _utc.weekday;

  Day addDays(int count) => Day(year, month, day + count);
  Day get monday => addDays(1 - weekday);
  int differenceInDays(Day other) => _utc.difference(other._utc).inDays;

  bool operator <(Day other) => compareTo(other) < 0;
  bool operator <=(Day other) => compareTo(other) <= 0;
  bool operator >(Day other) => compareTo(other) > 0;
  bool operator >=(Day other) => compareTo(other) >= 0;

  /// Minuit local suivant [now], y compris les jours de changement d'heure.
  static DateTime nextMidnight(DateTime now) =>
      DateTime(now.year, now.month, now.day + 1);

  @override
  int compareTo(Day other) => _utc.compareTo(other._utc);

  @override
  bool operator ==(Object other) => other is Day && other._utc == _utc;

  @override
  int get hashCode => _utc.hashCode;

  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
}
