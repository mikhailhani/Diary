import 'package:flutter_test/flutter_test.dart';

import 'package:diary/daily.dart';

void main() {
  test('One message a day, alternating between verses and poetry', () {
    final today = DateTime(2026, 11, 30, 23, 59);
    final tomorrow = DateTime(2026, 12, 1, 0, 1);
    expect(dayNumber(tomorrow), dayNumber(today) + 1);
    expect(isVerseDay(tomorrow), isNot(isVerseDay(today)));
    for (final date in [today, tomorrow, DateTime(2025)]) {
      final list = isVerseDay(date) ? verses : poems;
      expect(list, contains(messageFor(date)));
    }
    final nextTime = today.add(const Duration(days: 2));
    expect(messageFor(nextTime).text, isNot(messageFor(today).text));
  });
}
