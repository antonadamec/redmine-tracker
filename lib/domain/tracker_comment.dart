/// Doterajší tracker si čas od–do ukladá do komentára v Redmine:
/// `rmapp:text komentára;12:28:00-15:40:00`. Redmine sám pozná len trvanie.
class TrackerComment {
  const TrackerComment(this.text, this.from, this.to);

  final String text;

  /// Minúty od polnoci. Koniec po polnoci je viac ako 1440.
  final int from, to;

  static final _pattern = RegExp(
    r'^\s*rmapp:(.*);\s*'
    r'([01]?\d|2[0-3]):([0-5]\d)(?::[0-5]\d)?\s*-\s*'
    r'([01]?\d|2[0-3]):([0-5]\d)(?::[0-5]\d)?\s*$',
    dotAll: true,
  );

  /// null = bežný komentár, zobrazí sa tak, ako je.
  static TrackerComment? parse(String comment) {
    final m = _pattern.firstMatch(comment);
    if (m == null) return null;
    final from = int.parse(m[2]!) * 60 + int.parse(m[3]!);
    final to = int.parse(m[4]!) * 60 + int.parse(m[5]!);
    return TrackerComment(m[1]!.trim(), from, to < from ? to + 1440 : to);
  }
}
