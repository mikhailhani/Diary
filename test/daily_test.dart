import 'package:flutter_test/flutter_test.dart';
import 'package:diary/daily.dart';

void main() {
  test('Daily content alternates between original thoughts and questions', () {
    final today = DateTime(2026, 11, 30, 23, 59);
    final tomorrow = DateTime(2026, 12, 1, 0, 1);
    expect(dayNumber(tomorrow), dayNumber(today) + 1);
    expect(isQuestionDay(tomorrow), isNot(isQuestionDay(today)));
    for (final date in [today, tomorrow, DateTime(2025)]) {
      final list = isQuestionDay(date) ? questions : thoughts;
      expect(list, contains(messageFor(date)));
    }
    expect(messageFor(today).text, isNot(messageFor(today.add(const Duration(days: 2))).text));
  });

  test('Daily modes select thoughts, questions, or alternating content', () {
    final date = DateTime(2026, 12, 2);
    expect(messageOf(date, 1), thoughts[dayNumber(date).abs() % thoughts.length]);
    expect(messageOf(date, 2), questions[dayNumber(date).abs() % questions.length]);
    expect(showsQuestion(date, 2), isTrue);
    expect(showsQuestion(date, 1), isFalse);
  });

  test('Daily messages are original reflections, not attributed quotations', () {
    for (final message in [...thoughts, ...questions]) {
      expect(message.source, anyOf('تأمل مستقل', 'سؤال للتفكير'));
      expect(message.text.trim(), isNotEmpty);
    }
  });
}

