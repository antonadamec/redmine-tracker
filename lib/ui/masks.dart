import 'package:flutter/services.dart';

import '../domain/format.dart';

/// `7:08` sa v poli píše ako `07:08`, `5. 1. 2026` ako `05. 01. 2026`.
String fieldClock(int minute) => hm(minute).padLeft(5, '0');
String fieldDate(DateTime d) =>
    '${'${d.day}'.padLeft(2, '0')}. ${'${d.month}'.padLeft(2, '0')}. ${d.year}';

/// Maska z číslic s pevným počtom miest. Oddeľovače dopĺňa sama, písanie
/// v strede prepisuje a `7` sa v hodinách hneď zmení na `07:`.
class DigitMask extends TextInputFormatter {
  DigitMask.clock()
    : _groups = const [2, 2],
      _firstMax = const [2, 5],
      _separator = ':',
      _whole = _wholeClock;
  DigitMask.date()
    : _groups = const [2, 2, 4],
      _firstMax = const [3, 1, 9],
      _separator = '. ',
      _whole = _wholeDate;

  final List<int> _groups, _firstMax;
  final String _separator;

  /// Celý vložený text (napríklad zo schránky) prepíše do tvaru masky.
  final String? Function(String) _whole;

  static String? _wholeClock(String s) {
    final m = parseClock(s);
    return m == null ? null : fieldClock(m);
  }

  static String? _wholeDate(String s) {
    final d = parseSkDate(s);
    return d == null ? null : fieldDate(d);
  }

  static final _digit = RegExp(r'\d');
  static List<String> _digits(String s) => [
    for (final m in _digit.allMatches(s)) m[0]!,
  ];

  int get _length => _groups.fold(0, (a, b) => a + b);

  /// Skupina, do ktorej patrí číslica na mieste [index], a miesto v nej.
  (int, int) _place(int index) {
    var rest = index;
    for (final (g, n) in _groups.indexed) {
      if (rest < n) return (g, rest);
      rest -= n;
    }
    return (_groups.length, 0);
  }

  /// Koľko znakov zaberie prvých [count] číslic aj s oddeľovačmi.
  int _offset(int count, {required bool trailing}) {
    var separators = 0, end = 0;
    for (final n in _groups.take(_groups.length - 1)) {
      end += n;
      if (count > end || (trailing && count == end)) separators++;
    }
    return count + separators * _separator.length;
  }

  TextEditingValue _value(List<String> digits, int caret, bool trailing) {
    final text = StringBuffer();
    for (final (i, d) in digits.indexed) {
      if (i > 0 && _place(i).$2 == 0) text.write(_separator);
      text.write(d);
    }
    final n = digits.length;
    if (trailing && n > 0 && n < _length && _place(n).$2 == 0) {
      text.write(_separator);
    }
    return TextEditingValue(
      text: '$text',
      selection: TextSelection.collapsed(
        offset: _offset(caret, trailing: trailing).clamp(0, text.length),
      ),
    );
  }

  @override
  TextEditingValue formatEditUpdate(TextEditingValue old, TextEditingValue n) {
    if (n.text == old.text) return n;
    final sel = old.selection.isValid
        ? old.selection
        : TextSelection.collapsed(offset: old.text.length);
    final before = sel.textBefore(old.text), after = sel.textAfter(old.text);
    final added = n.text.length - before.length - after.length;
    if (added > 0 && n.text.startsWith(before) && n.text.endsWith(after)) {
      final typed = n.text.substring(before.length, before.length + added);
      if (added > 1) {
        final whole = _whole(typed.trim()) ?? _whole(n.text.trim());
        if (whole != null) {
          return TextEditingValue(
            text: whole,
            selection: TextSelection.collapsed(offset: whole.length),
          );
        }
      }
      return _type(
        _digits(before),
        after.isEmpty ? [] : _digits(sel.textInside(old.text) + after),
        typed,
      );
    }
    return _delete(old, n);
  }

  TextEditingValue _type(List<String> done, List<String> rest, String typed) {
    void put(String d) {
      done.add(d);
      if (rest.isNotEmpty) rest.removeAt(0);
    }

    for (final ch in typed.split('')) {
      final (group, place) = _place(done.length);
      if (_digit.hasMatch(ch)) {
        if (group == _groups.length) break;
        if (place == 0 && int.parse(ch) > _firstMax[group]) put('0');
        put(ch);
      } else if (place == 1 && group < _groups.length - 1) {
        // „7:“ znamená „07:“.
        done.insert(done.length - 1, '0');
        if (rest.isNotEmpty) rest.removeAt(0);
      }
    }
    return _value([...done, ...rest], done.length, true);
  }

  TextEditingValue _delete(TextEditingValue old, TextEditingValue n) {
    final digits = _digits(n.text);
    final at = n.selection.isValid ? n.selection.start : n.text.length;
    var caret = _digits(n.text.substring(0, at)).length;
    if (digits.length == _digits(old.text).length) {
      // Zmazal sa len oddeľovač, myslela sa číslica vedľa neho.
      if (at < old.selection.start) {
        if (caret > 0) digits.removeAt(--caret);
      } else if (caret < digits.length) {
        digits.removeAt(caret);
      }
    }
    return _value(digits.take(_length).toList(), caret, false);
  }
}

/// Trvanie sa píše sprava ako na mikrovlnke: `130` je `1:30`. Ide aj `1:30`,
/// `1,5` a `45m`.
class LengthMask extends TextInputFormatter {
  static final _free = RegExp('[,.mhMH]');
  static final _start = RegExp(r'^0:0?(\d{1,2})([:,.mh])$');
  static final _colon = RegExp(r'^\d{1,2}:\d?$');

  @override
  TextEditingValue formatEditUpdate(TextEditingValue old, TextEditingValue n) {
    TextEditingValue end(String s) => TextEditingValue(
      text: s,
      selection: TextSelection.collapsed(offset: s.length),
    );
    final t = n.text;
    final deleted = t.length < old.text.length && old.selection.isCollapsed;
    final start = deleted ? null : _start.firstMatch(t);
    if (start != null) return end('${start[1]}${start[2]}');
    if (_free.hasMatch(t) || (!deleted && _colon.hasMatch(t))) return n;
    var digits = t
        .replaceAll(RegExp(r'\D'), '')
        .replaceFirst(RegExp('^0+'), '');
    if (digits.isEmpty) return end(deleted || t.isEmpty ? '' : '0:00');
    if (digits.length > 4) digits = digits.substring(0, 4);
    digits = digits.padLeft(3, '0');
    final split = digits.length - 2;
    return end('${digits.substring(0, split)}:${digits.substring(split)}');
  }
}
