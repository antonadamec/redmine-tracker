import 'dart:convert';
import 'dart:typed_data';

import '../domain/format.dart';
import 'report.dart';

/// CSV pre slovenský Excel: UTF-8 so značkou BOM, bodkočiarka, desatinná
/// čiarka.
Uint8List writeCsv(MonthReport report) {
  final lines = [
    [
      'Dátum', 'Od', 'Do', 'Trvanie', 'Hodiny', 'Úloha', 'Názov úlohy', //
      'Projekt', 'Aktivita', 'Komentár', 'Stav',
    ],
    for (final r in report.rows)
      [
        _date(r.day),
        r.from == null ? '' : hm(r.from!),
        r.to == null ? '' : hm(endOfDayMinute(r.to!)),
        hm(r.minutes),
        decimalHours(r.hours),
        r.issue.isNone ? '' : '${r.issue.id}',
        _text(r.issue.subject),
        _text(r.issue.project),
        _text(r.activity),
        _text(r.comment),
        r.state,
      ],
  ];
  return utf8.encode(
    '\uFEFF${lines.map((l) => '${l.map(_quote).join(';')}\r\n').join()}',
  );
}

String _date(DateTime d) =>
    '${'${d.day}'.padLeft(2, '0')}.${'${d.month}'.padLeft(2, '0')}.${d.year}';

/// Text ako „- oprava“ alebo „=A1“ by Excel bral ako vzorec.
String _text(String s) => s.startsWith(RegExp(r'[=+\-@\t]')) ? "'$s" : s;

String _quote(String s) =>
    s.contains(RegExp('[;"\r\n]')) ? '"${s.replaceAll('"', '""')}"' : s;
