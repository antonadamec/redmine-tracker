import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart';

import '../domain/format.dart';
import 'report.dart';

const _ink = PdfColor.fromInt(0xFF17211F);
const _muted = PdfColor.fromInt(0xFF56605D);
const _line = PdfColor.fromInt(0xFFD9DAD6);
const _soft = PdfColor.fromInt(0xFFE3EFF1);
const _warning = PdfColor.fromInt(0xFFA84300);

/// Výkaz na A4: súčty podľa úloh a pod nimi záznamy po dňoch.
Future<Uint8List> writePdf(MonthReport report) async {
  Future<Font> font(String name) async =>
      Font.ttf(await rootBundle.load('assets/fonts/$name.ttf'));
  final regular = await font('RedHatText_400Regular');
  final bold = await font('RedHatText_700Bold');
  final display = await font('RedHatDisplay_700Bold');
  final doc = Document(
    title: 'Výkaz času, ${report.title}',
    author: report.person,
    theme:
        ThemeData.withFont(
          base: regular,
          bold: bold,
          italic: regular,
          boldItalic: bold,
        ).copyWith(
          defaultTextStyle: TextStyle(
            font: regular,
            fontBold: bold,
            fontSize: 9.5,
            color: _ink,
            lineSpacing: 1.5,
          ),
        ),
  );
  final strong = TextStyle(fontWeight: FontWeight.bold);
  const small = TextStyle(fontSize: 8.5, color: _muted);
  const bottom = BoxDecoration(
    border: Border(bottom: BorderSide(color: _line, width: .6)),
  );

  Widget duration(int minutes, {TextStyle? style}) => SizedBox(
    width: 44,
    child: Text(hm(minutes), textAlign: TextAlign.right, style: style),
  );
  Widget entry(ReportRow r) => Container(
    decoration: bottom,
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 66,
          child: r.from == null || r.to == null
              ? Text('bez času', style: small)
              : Text('${hm(r.from!)}–${hm(endOfDayMinute(r.to!))}'),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_plain(r.issue.label, 300)),
              if (r.comment.isNotEmpty)
                Text(_plain(r.comment, 1500), style: small),
            ],
          ),
        ),
        SizedBox(width: 10),
        SizedBox(width: 84, child: Text(_plain(r.activity, 80), style: small)),
        SizedBox(
          width: 62,
          child: Text(
            r.state,
            style: r.sent ? small : small.copyWith(color: _warning),
          ),
        ),
        duration(r.minutes),
      ],
    ),
  );

  doc.addPage(
    MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const EdgeInsets.fromLTRB(40, 40, 40, 32),
      maxPages: 2000,
      footer: (c) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Výkaz času, ${report.title}', style: small),
            Text('${c.pageNumber} / ${c.pagesCount}', style: small),
          ],
        ),
      ),
      build: (_) => [
        Text(
          'Výkaz času',
          style: TextStyle(font: display, fontBold: display, fontSize: 22),
        ),
        SizedBox(height: 4),
        Text(
          [
            report.title,
            if (report.person.isNotEmpty) _plain(report.person, 100),
          ].join(', '),
          style: const TextStyle(fontSize: 12),
        ),
        SizedBox(height: 4),
        Text(_plain(report.filterLabel, 1500), style: small),
        SizedBox(height: 14),
        Text(
          '${hm(report.minutes)} h',
          style: TextStyle(font: display, fontBold: display, fontSize: 18),
        ),
        if (report.unsentMinutes > 0)
          Text(
            'Z toho ${hm(report.unsentMinutes)} h ešte nie je v Redmine.',
            style: small.copyWith(color: _warning),
          ),
        SizedBox(height: 14),
        Container(
          color: _soft,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
          child: Row(
            children: [
              Expanded(child: Text('Úloha', style: strong)),
              SizedBox(
                width: 60,
                child: Text(
                  'Trvanie',
                  style: strong,
                  textAlign: TextAlign.right,
                ),
              ),
            ],
          ),
        ),
        for (final t in report.byIssue)
          Container(
            decoration: bottom,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_plain(t.issue.label, 300)),
                      if (t.issue.project.isNotEmpty)
                        Text(_plain(t.issue.project, 150), style: small),
                    ],
                  ),
                ),
                duration(t.minutes),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
          child: Row(
            children: [
              Expanded(child: Text('Spolu', style: strong)),
              duration(report.minutes, style: strong),
            ],
          ),
        ),
        SizedBox(height: 14),
        for (final MapEntry(key: day, value: rows) in report.byDay.entries) ...[
          // Nadpis dňa neostane na konci strany sám.
          Inseparable(
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 8),
                  color: _soft,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      Expanded(child: Text(longDay(day), style: strong)),
                      duration(
                        rows.fold(0, (s, r) => s + r.minutes),
                        style: strong,
                      ),
                    ],
                  ),
                ),
                entry(rows.first),
              ],
            ),
          ),
          for (final r in rows.skip(1)) entry(r),
        ],
      ],
    ),
  );
  return doc.save();
}

/// Jeden odsek obmedzenej dĺžky, aby sa záznam vždy zmestil na stranu.
String _plain(String s, int length) =>
    cut(s.replaceAll(RegExp(r'\s+'), ' ').trim(), length);
