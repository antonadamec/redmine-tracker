import 'package:flutter_test/flutter_test.dart';
import 'package:redmine_tracker/platform/windows_desktop.dart';

void main() {
  test('čas od poslednej aktivity prežije pretečenie počítadla Windows', () {
    expect(inputAge(5000, 2000), const Duration(seconds: 3));
    expect(inputAge(1000, 0xFFFFFFFF - 999), const Duration(seconds: 2));
    expect(inputAge(7, 7), Duration.zero);
  });
}
