import 'package:material_ui/material_ui.dart';

import '../data/database.dart';
import '../domain/balance.dart';
import '../domain/format.dart';
import '../domain/models.dart';
import '../services/app_controller.dart';
import '../services/entry_service.dart';
import 'issue_link.dart';
import 'masks.dart';
import 'theme.dart';
import 'time_fields.dart';
import 'widgets.dart';

enum _Mode { day, part, range }

class AbsenceDialog extends StatefulWidget {
  const AbsenceDialog({
    super.key,
    required this.day,
    this.absence,
    this.typeId,
  });

  /// Predvybraný typ novej neprítomnosti.
  final int? typeId;
  final DateTime day;
  final Absence? absence;
  @override
  State<AbsenceDialog> createState() => _AbsenceDialogState();
}

class _AbsenceDialogState extends State<AbsenceDialog> {
  late final AppController app = AppScope.read(context);
  late final Absence? old = widget.absence;
  late _Mode mode = old?.minutes == null ? _Mode.day : _Mode.part;
  late int type = old?.typeId ?? widget.typeId ?? app.absenceTypes.first.id;
  late AbsenceEffect effect = old?.effect ?? _typeEffect;
  late final int _from = old?.fromMinute ?? 480;
  late final date = TextEditingController(text: fieldDate(widget.day));
  late final last = TextEditingController(text: fieldDate(widget.day));
  late final from = TextEditingController(text: fieldClock(_from));
  late final to = TextEditingController(
    text: fieldClock(_from + (old?.minutes ?? 180)),
  );
  late final length = TextEditingController(text: hm(old?.minutes ?? 180));
  late final note = TextEditingController(text: old?.note ?? '');
  String? error;

  AbsenceType get _type => app.absenceTypes.firstWhere((t) => t.id == type);
  AbsenceEffect get _typeEffect => _type.effect;

  /// Nová neprítomnosť typu s úlohou sa zapíše do nej, ak to nevypne.
  bool _toIssue = true;
  bool get _linked => old == null && _type.issueId != null;
  bool get _logs => _linked && _toIssue;

  @override
  void dispose() {
    for (final t in [date, last, from, to, length, note]) {
      t.dispose();
    }
    super.dispose();
  }

  void _syncLength() {
    final a = parseClock(from.text), b = parseClock(to.text);
    if (a != null && b != null && b > a) length.text = hm(b - a);
    setState(() {});
  }

  void _syncEnd() {
    final a = parseClock(from.text), n = parseDuration(length.text);
    if (a != null && n != null && a + n <= 1440) to.text = fieldClock(a + n);
    setState(() {});
  }

  int? get _minutes => mode == _Mode.part ? parseDuration(length.text) : null;

  Future<void> _save() async {
    final a = parseSkDate(date.text);
    final b = mode == _Mode.range ? parseSkDate(last.text) : a;
    if (a == null || b == null) {
      return setState(() => error = 'Dátum napíšte v tvare 16. 12. 2026.');
    }
    if (b.isBefore(a) || b.difference(a).inDays > 366) {
      return setState(() => error = 'Posledný deň musí byť po prvom.');
    }
    if (mode == _Mode.part &&
        (parseClock(from.text) == null || parseClock(to.text) == null)) {
      return setState(() => error = 'Opravte čas, napríklad 09:55.');
    }
    if (mode == _Mode.part &&
        parseClock(from.text)! + (_minutes ?? 0) != parseClock(to.text)) {
      return setState(
        () => error = 'Koniec musí byť po začiatku v ten istý deň.',
      );
    }
    if (mode == _Mode.part && (_minutes ?? 0) < 1) {
      return setState(() => error = 'Trvanie napíšte v tvare 3:00.');
    }
    try {
      final fromMinute = mode == _Mode.part ? parseClock(from.text) : null;
      if (_logs) {
        await app.logAbsence(
          type: _type,
          first: a,
          last: b,
          minutes: _minutes,
          fromMinute: fromMinute,
          note: note.text,
        );
        if (mounted) Navigator.pop(context);
        return;
      }
      await app.saveAbsence(
        replaces: old?.id,
        typeId: type,
        first: a,
        last: b,
        minutes: _minutes,
        fromMinute: fromMinute,
        effect: effect == _typeEffect ? null : effect,
        note: note.text.trim(),
      );
      if (mounted) Navigator.pop(context);
    } on UserError catch (e) {
      setState(() => error = e.message);
    }
  }

  String get _where => _logs
      ? 'Pribudne medzi záznamy na odoslanie. Do Redmine odíde, až keď ho '
            'odošlete.'
      : 'Ostáva v tomto ${app.here}, do Redmine sa neposiela.';

  Widget _preview() {
    final c = context.c;
    final day = parseSkDate(date.text);
    if (day == null || mode == _Mode.range) {
      return Text(
        mode == _Mode.range
            ? 'Víkendy, sviatky a dni bez fondu sa preskočia. $_where'
            : _where,
        style: TextStyle(fontSize: 14, color: c.muted),
      );
    }
    final current = app.dayBalance(day);
    final result = evaluateDay(
      day: day,
      scheduledFund: current.baseFund,
      worked: current.worked,
      absences: [
        for (final a in app.absences)
          if (a.day == day && a.id != old?.id) app.absencePart(a),
        AbsencePart('', _minutes, effect),
      ],
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: c.bg,
        borderRadius: BorderRadius.circular(dialogInner),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  current.baseFund == 0
                      ? 'Tento deň je voľný, neprítomnosť nič nezmení.'
                      : 'Odpracované ${hm(result.worked)}, neprítomnosť '
                            '${hm(result.absences.last.minutes!)}, '
                            'fond ${hm(current.baseFund)}.',
                  style: const TextStyle(fontSize: 14),
                ),
                Text(_where, style: TextStyle(fontSize: 14, color: c.muted)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Zostatok dňa',
                style: TextStyle(fontSize: 13, color: c.muted),
              ),
              Text(
                signedHm(result.balance),
                style: display(24, color: c.balance(result.balance)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AppDialog(
    title: old == null ? 'Pridať neprítomnosť' : 'Upraviť neprítomnosť',
    actions: [
      if (old != null)
        dialogButton(
          'Zmazať',
          kind: Kind.danger,
          icon: Icons.delete_outline_rounded,
          onPressed: () async {
            await app.deleteAbsence(old!.id);
            if (context.mounted) Navigator.pop(context);
          },
        ),
      const Spacer(),
      dialogButton('Zrušiť', onPressed: () => Navigator.pop(context)),
      dialogButton(
        old == null ? 'Pridať' : 'Uložiť',
        kind: Kind.primary,
        onPressed: _save,
      ),
    ],
    children: [
      if (error != null) WarningBox(error!),
      AppSelect<int>(
        label: 'Typ',
        radius: dialogInner,
        options: [for (final t in app.absenceTypes) (t.id, t.name)],
        value: type,
        onChanged: (v) => setState(() {
          type = v;
          effect = _typeEffect;
        }),
      ),
      if (_linked)
        Row(
          spacing: 12,
          children: [
            Expanded(
              child: IssueText(
                app.issueRef(_type.issueId),
                before: 'Zapísať do úlohy ',
                maxLines: 1,
                style: const TextStyle(fontSize: 14),
              ),
            ),
            Semantics(
              label: 'Zapísať do úlohy v Redmine',
              child: Switch(
                value: _toIssue,
                onChanged: (v) => setState(() {
                  _toIssue = v;
                  effect = _typeEffect;
                }),
              ),
            ),
          ],
        ),
      Segmented<_Mode>(
        expand: true,
        options: {
          _Mode.day: 'Celý deň',
          _Mode.part: 'Časť dňa',
          if (old == null) _Mode.range: 'Viac dní',
        },
        value: mode,
        onChanged: (v) => setState(() => mode = v),
      ),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Expanded(
            flex: 4,
            child: DateField(
              controller: date,
              label: mode == _Mode.range ? 'Prvý deň' : 'Dátum',
              radius: dialogInner,
              onChanged: (_) => setState(() {}),
            ),
          ),
          if (mode == _Mode.range)
            Expanded(
              flex: 4,
              child: DateField(
                controller: last,
                label: 'Posledný deň',
                radius: dialogInner,
              ),
            ),
          if (mode == _Mode.part) ...[
            Expanded(
              flex: 3,
              child: ClockField(
                controller: from,
                label: 'Od',
                radius: dialogInner,
                onChanged: (_) => _syncEnd(),
              ),
            ),
            Expanded(
              flex: 3,
              child: ClockField(
                controller: to,
                after: () => parseClock(from.text),
                label: 'Do',
                radius: dialogInner,
                onChanged: (_) => _syncLength(),
              ),
            ),
            Expanded(
              flex: 3,
              child: LengthField(
                controller: length,
                radius: dialogInner,
                onChanged: (_) => _syncEnd(),
              ),
            ),
          ],
        ],
      ),
      if (!_logs)
        AppSelect<AbsenceEffect>(
          label: 'Vplyv na zostatok',
          radius: dialogInner,
          options: [for (final e in AbsenceEffect.values) (e, e.label)],
          value: effect,
          onChanged: (v) => setState(() => effect = v),
        ),
      AppField(
        controller: note,
        label: _logs ? 'Komentár' : 'Poznámka',
        hint: _logs ? _type.name : null,
        radius: dialogInner,
      ),
      _preview(),
    ],
  );
}
