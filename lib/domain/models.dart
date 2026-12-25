/// Stav lokálneho záznamu.
///
/// draft: len v počítači, dá sa upraviť
/// sending: práve prebieha POST
/// verifying: Redmine neodpovedal jednoznačne, treba overiť, či záznam vznikol
/// failed: Redmine záznam odmietol, dá sa opraviť a odoslať znova
/// sent: je v Redmine, uzamknutý
enum EntryStatus {
  draft,
  sending,
  verifying,
  failed,
  sent;

  bool get editable => this == draft || this == failed;
}

/// Ako neprítomnosť ovplyvní zostatok.
enum AbsenceEffect {
  worked('Počíta sa ako odpracované'),
  reducesFund('Zníži fond'),
  fromBalance('Uberie zo zostatku');

  const AbsenceEffect(this.label);
  final String label;
}

/// Úloha, na ktorú sa zapisuje čas.
class IssueRef {
  const IssueRef(this.id, this.subject, this.project);
  final int id;
  final String subject;
  final String project;

  /// Časovač spustený naprázdno, úloha sa doplní pred odoslaním.
  static const none = IssueRef(0, 'Bez úlohy', '');
  bool get isNone => id == 0;

  /// `#123 Názov`
  String get label => isNone ? subject : '#$id $subject';

  @override
  bool operator ==(Object other) => other is IssueRef && other.id == id;
  @override
  int get hashCode => id;
}
