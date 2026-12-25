import 'dart:math';

/// To podstatné zo záznamu na porovnanie, nech je lokálny alebo z Redmine.
class TimeFacts {
  const TimeFacts({
    required this.id,
    required this.issueId,
    required this.day,
    required this.activityId,
    required this.minutes,
  });
  final int id;
  final int issueId;
  final DateTime day;
  final int? activityId;
  final int minutes;
}

/// O koľko sa môže líšiť trvanie, aby išlo o ten istý čas: 5 minút alebo 10 %.
int duplicateTolerance(int minutes) => max(5, (minutes * 0.1).round());

/// Nájde neodoslané záznamy, ktoré už asi niekto ručne zapísal v Redmine.
/// Každý záznam z Redmine sa použije najviac raz, najprv najbližšie trvania.
/// [separated] sú dvojice, o ktorých používateľ povedal, že sú to dva záznamy.
Map<int, int> findDuplicates(
  Iterable<TimeFacts> local,
  Iterable<TimeFacts> remote, {
  Set<(int, int)> separated = const {},
}) {
  final pairs = <(int, int, int)>[];
  for (final l in local) {
    for (final r in remote) {
      if (l.issueId != r.issueId || l.day != r.day) continue;
      if (l.activityId != null && l.activityId != r.activityId) continue;
      if (separated.contains((l.id, r.id))) continue;
      final diff = (l.minutes - r.minutes).abs();
      if (diff <= duplicateTolerance(max(l.minutes, r.minutes))) {
        pairs.add((diff, l.id, r.id));
      }
    }
  }
  pairs.sort((a, b) {
    for (final c in [
      a.$1.compareTo(b.$1),
      a.$2.compareTo(b.$2),
      a.$3.compareTo(b.$3),
    ]) {
      if (c != 0) return c;
    }
    return 0;
  });
  final result = <int, int>{};
  final used = <int>{};
  for (final (_, l, r) in pairs) {
    if (result.containsKey(l) || used.contains(r)) continue;
    result[l] = r;
    used.add(r);
  }
  return result;
}
