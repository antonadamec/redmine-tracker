import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../domain/format.dart';
import 'report.dart';

/// Štýly buniek, poradie zodpovedá `cellXfs` v [_styles].
enum _Style { text, header, date, time, hours, total, totalTime, totalHours }

const _main = 'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
const _office =
    'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
const _package = 'http://schemas.openxmlformats.org/package/2006';
const _head = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n';

/// Zošit s hárkami Záznamy a Podľa úloh. Dátumy, časy a trvania sú čísla
/// s formátom, takže sa s nimi dá v Exceli počítať.
Uint8List writeXlsx(MonthReport report) {
  final archive = Archive();
  void add(String name, String xml) {
    final bytes = utf8.encode('$_head$xml');
    archive.addFile(ArchiveFile.bytes(name, bytes));
  }

  add(
    '[Content_Types].xml',
    '<Types xmlns="$_package/content-types">'
        '<Default Extension="rels" ContentType='
        '"application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '${[('workbook', 'sheet.main'), ('styles', 'styles'), ('worksheets/sheet1', 'worksheet'), ('worksheets/sheet2', 'worksheet')].map((p) => '<Override PartName="/xl/${p.$1}.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.${p.$2}+xml"/>').join()}'
        '</Types>',
  );
  add(
    '_rels/.rels',
    '<Relationships xmlns="$_package/relationships">'
        '<Relationship Id="rId1" Type="$_office/officeDocument" '
        'Target="xl/workbook.xml"/></Relationships>',
  );
  final last = report.rows.length + 1;
  add(
    'xl/workbook.xml',
    '<workbook xmlns="$_main" xmlns:r="$_office"><sheets>'
        '<sheet name="Záznamy" sheetId="1" r:id="rId1"/>'
        '<sheet name="Podľa úloh" sheetId="2" r:id="rId2"/></sheets>'
        '<definedNames>'
        '<definedName name="_xlnm._FilterDatabase" localSheetId="0" '
        "hidden=\"1\">'Záznamy'!\$A\$1:\$K\$$last</definedName>"
        '<definedName name="_xlnm.Print_Titles" localSheetId="0">'
        "'Záznamy'!\$1:\$1</definedName>"
        '</definedNames></workbook>',
  );
  add(
    'xl/_rels/workbook.xml.rels',
    '<Relationships xmlns="$_package/relationships">'
        '<Relationship Id="rId1" Type="$_office/worksheet" '
        'Target="worksheets/sheet1.xml"/>'
        '<Relationship Id="rId2" Type="$_office/worksheet" '
        'Target="worksheets/sheet2.xml"/>'
        '<Relationship Id="rId3" Type="$_office/styles" '
        'Target="styles.xml"/></Relationships>',
  );
  add('xl/styles.xml', _styles);
  add(
    'xl/worksheets/sheet1.xml',
    _sheet(
      widths: [13, 8, 8, 10, 10, 10, 44, 24, 18, 50, 14],
      filter: 'A1:K$last',
      rows: [
        [
          for (final h in const [
            'Dátum', 'Od', 'Do', 'Trvanie', 'Hodiny', 'Úloha', //
            'Názov úlohy', 'Projekt', 'Aktivita', 'Komentár', 'Stav',
          ])
            _Cell.text(h, _Style.header),
        ],
        for (final r in report.rows)
          [
            _Cell.number(
              r.day.difference(DateTime.utc(1899, 12, 30)).inDays,
              _Style.date,
            ),
            _time(r.from),
            _time(r.to == null ? null : endOfDayMinute(r.to!)),
            _time(r.minutes),
            _Cell.number(r.hours, _Style.hours),
            r.issue.isNone
                ? const _Cell.text('')
                : _Cell.number(r.issue.id, _Style.text),
            _Cell.text(r.issue.subject),
            _Cell.text(r.issue.project),
            _Cell.text(r.activity),
            _Cell.text(r.comment),
            _Cell.text(r.state),
          ],
        [
          const _Cell.text('Spolu', _Style.total),
          const _Cell.text('', _Style.total),
          const _Cell.text('', _Style.total),
          // 109 = súčet len viditeľných riadkov, reaguje na filter.
          _Cell.number(
            report.minutes / 1440,
            _Style.totalTime,
            'SUBTOTAL(109,D2:D$last)',
          ),
          _Cell.number(
            report.hours,
            _Style.totalHours,
            'SUBTOTAL(109,E2:E$last)',
          ),
          for (var i = 0; i < 6; i++) const _Cell.text('', _Style.total),
        ],
      ],
    ),
  );
  final lastIssue = report.byIssue.length + 1;
  add(
    'xl/worksheets/sheet2.xml',
    _sheet(
      widths: [10, 60, 28, 10, 10],
      rows: [
        [
          for (final h in const [
            'Úloha', 'Názov úlohy', 'Projekt', 'Trvanie', 'Hodiny', //
          ])
            _Cell.text(h, _Style.header),
        ],
        for (final t in report.byIssue)
          [
            t.issue.isNone
                ? const _Cell.text('')
                : _Cell.number(t.issue.id, _Style.text),
            _Cell.text(t.issue.subject),
            _Cell.text(t.issue.project),
            _time(t.minutes),
            _Cell.number(t.hours, _Style.hours),
          ],
        [
          const _Cell.text('Spolu', _Style.total),
          const _Cell.text('', _Style.total),
          const _Cell.text('', _Style.total),
          _Cell.number(
            report.minutes / 1440,
            _Style.totalTime,
            'SUM(D2:D$lastIssue)',
          ),
          _Cell.number(report.hours, _Style.totalHours, 'SUM(E2:E$lastIssue)'),
        ],
      ],
    ),
  );
  return ZipEncoder().encodeBytes(archive);
}

_Cell _time(int? minutes) => minutes == null
    ? const _Cell.text('')
    : _Cell.number(minutes / 1440, _Style.time);

class _Cell {
  const _Cell.text(this.text, [this.style = _Style.text])
    : number = null,
      formula = null;
  const _Cell.number(this.number, this.style, [this.formula]) : text = '';
  final String text;
  final num? number;
  final _Style style;
  final String? formula;

  String xml(String ref) {
    final open = '<c r="$ref" s="${style.index}"';
    if (number != null) {
      final f = formula == null ? '' : '<f>$formula</f>';
      return '$open>$f<v>$number</v></c>';
    }
    return text.isEmpty
        ? '$open/>'
        : '$open t="inlineStr"><is><t xml:space="preserve">'
              '${_escape(text)}</t></is></c>';
  }
}

String _sheet({
  required List<double> widths,
  required List<List<_Cell>> rows,
  String? filter,
}) {
  final b = StringBuffer()
    ..write('<worksheet xmlns="$_main">')
    ..write('<sheetPr><pageSetUpPr fitToPage="1"/></sheetPr>')
    ..write('<sheetViews><sheetView workbookViewId="0">')
    ..write('<pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" ')
    ..write('state="frozen"/></sheetView></sheetViews><cols>');
  for (final (i, w) in widths.indexed) {
    b.write('<col min="${i + 1}" max="${i + 1}" width="$w" customWidth="1"/>');
  }
  b.write('</cols><sheetData>');
  for (final (y, row) in rows.indexed) {
    b.write('<row r="${y + 1}">');
    for (final (x, cell) in row.indexed) {
      b.write(cell.xml('${String.fromCharCode(65 + x)}${y + 1}'));
    }
    b.write('</row>');
  }
  b.write('</sheetData>');
  if (filter != null) b.write('<autoFilter ref="$filter"/>');
  b
    ..write('<pageSetup paperSize="9" orientation="landscape" ')
    ..write('fitToHeight="0"/></worksheet>');
  return '$b';
}

/// Bunka v Exceli má najviac 32 767 znakov a XML nepozná riadiace znaky.
String _escape(String s) => const HtmlEscape(HtmlEscapeMode.element).convert(
  cut(s, 32000).replaceAll(
    RegExp('[\u0000-\u0008\u000B\u000C\u000E-\u001F\uFFFE\uFFFF]'),
    '',
  ),
);

const _styles =
    '<styleSheet xmlns="$_main">'
    '<numFmts count="2">'
    '<numFmt numFmtId="164" formatCode="d&quot;. &quot;m&quot;. &quot;yyyy"/>'
    '<numFmt numFmtId="165" formatCode="[h]:mm"/></numFmts>'
    '<fonts count="2"><font><sz val="11"/><name val="Calibri"/></font>'
    '<font><b/><sz val="11"/><name val="Calibri"/></font></fonts>'
    '<fills count="3"><fill><patternFill patternType="none"/></fill>'
    '<fill><patternFill patternType="gray125"/></fill>'
    '<fill><patternFill patternType="solid"><fgColor rgb="FFE3EFF1"/>'
    '</patternFill></fill></fills>'
    '<borders count="2"><border/><border><left/><right/>'
    '<top style="thin"><color rgb="FF858D8A"/></top><bottom/></border>'
    '</borders>'
    '<cellStyleXfs count="1"><xf/></cellStyleXfs>'
    '<cellXfs count="8">'
    '<xf applyAlignment="1"><alignment vertical="top" wrapText="1"/></xf>'
    '<xf fontId="1" fillId="2" applyFont="1" applyFill="1"/>'
    '<xf numFmtId="164" applyNumberFormat="1" applyAlignment="1">'
    '<alignment vertical="top"/></xf>'
    '<xf numFmtId="165" applyNumberFormat="1" applyAlignment="1">'
    '<alignment vertical="top"/></xf>'
    '<xf numFmtId="2" applyNumberFormat="1" applyAlignment="1">'
    '<alignment vertical="top"/></xf>'
    '<xf fontId="1" borderId="1" applyFont="1" applyBorder="1"/>'
    '<xf numFmtId="165" fontId="1" borderId="1" applyNumberFormat="1" '
    'applyFont="1" applyBorder="1"/>'
    '<xf numFmtId="2" fontId="1" borderId="1" applyNumberFormat="1" '
    'applyFont="1" applyBorder="1"/>'
    '</cellXfs><cellStyles count="1">'
    '<cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles></styleSheet>';
