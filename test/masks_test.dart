import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redmine_tracker/ui/masks.dart';

/// Píše po znakoch ako klávesnica, `<` je Backspace. Začína s označeným textom.
String type(TextInputFormatter mask, String keys, {String text = '', int? at}) {
  var v = TextEditingValue(
    text: text,
    selection: at == null
        ? TextSelection(baseOffset: 0, extentOffset: text.length)
        : TextSelection.collapsed(offset: at),
  );
  for (final k in keys.split('')) {
    final s = v.selection;
    final next = k == '<' && s.isCollapsed
        ? TextEditingValue(
            text: v.text.replaceRange(s.start - 1, s.start, ''),
            selection: TextSelection.collapsed(offset: s.start - 1),
          )
        : TextEditingValue(
            text: v.text.replaceRange(s.start, s.end, k == '<' ? '' : k),
            selection: TextSelection.collapsed(
              offset: s.start + (k == '<' ? 0 : 1),
            ),
          );
    v = mask.formatEditUpdate(v, next);
  }
  return v.text;
}

void main() {
  test('čas', () {
    final m = DigitMask.clock();
    expect(type(m, '0708', text: '09:15'), '07:08');
    expect(type(m, '708'), '07:08');
    expect(type(m, '7:08'), '07:08');
    expect(type(m, '1:05'), '01:05');
    expect(type(m, '12'), '12:');
    expect(type(m, '12<'), '1');
    expect(type(m, '12305'), '12:30', reason: 'viac číslic sa nezmestí');
    expect(type(m, '1130', text: '07:08', at: 0), '11:30');
    expect(type(m, '4', text: '07:08', at: 3), '07:48');
    expect(type(m, '<', text: '07:08', at: 5), '07:0');
    expect(type(m, '<', text: '07:08'), '');
  });

  test('dátum', () {
    final m = DigitMask.date();
    expect(type(m, '25122026', text: '01. 01. 2020'), '25. 12. 2026');
    expect(type(m, '5122026'), '05. 12. 2026');
    expect(type(m, '5.1.2026'), '05. 01. 2026');
    expect(type(m, '26', text: '25. 12. 2026', at: 0), '26. 12. 2026');
    expect(type(m, '2512<'), '25. 1');
  });

  test('trvanie', () {
    final m = LengthMask();
    expect(type(m, '130', text: '0:45'), '1:30');
    expect(type(m, '45'), '0:45');
    expect(type(m, '1:30'), '1:30');
    expect(type(m, '1,5'), '1,5');
    expect(type(m, '45m'), '45m');
    expect(type(m, '130<'), '0:13');
    expect(type(m, '1030'), '10:30');
  });

  test('vloženie zo schránky', () {
    TextEditingValue paste(TextInputFormatter m, String s) =>
        m.formatEditUpdate(
          TextEditingValue.empty,
          TextEditingValue(
            text: s,
            selection: TextSelection.collapsed(offset: s.length),
          ),
        );
    expect(paste(DigitMask.clock(), '7:08').text, '07:08');
    expect(paste(DigitMask.date(), '5.1.2026').text, '05. 01. 2026');
    expect(paste(DigitMask.date(), '25. 12. 2026').text, '25. 12. 2026');
  });
}
