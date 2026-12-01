import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:diary/text_marks.dart';

void main() {
  RichDiaryController redWorld() {
    final c = RichDiaryController(text: 'hello world');
    c.selection = const TextSelection(baseOffset: 6, extentOffset: 11);
    c.format((m) => m.withColor(0xFFFF0000));
    return c;
  }

  test('Formatting changes only the selected part and is saved', () {
    final c = redWorld();
    final marks = decodeMarks(c.styles, c.text.length);
    expect(marks[0], TextMark.plain);
    expect(marks[5], TextMark.plain);
    expect(marks[6].color, 0xFFFF0000);
    expect(marks[10].color, 0xFFFF0000);
  });

  test('Formatting moves with the text', () {
    final c = redWorld();
    c.value = const TextEditingValue(
      text: 'oh hello world',
      selection: TextSelection.collapsed(offset: 3),
    );
    var marks = decodeMarks(c.styles, c.text.length);
    expect(marks[8], TextMark.plain);
    expect(marks[9].color, 0xFFFF0000);

    c.value = const TextEditingValue(
      text: 'hello world',
      selection: TextSelection.collapsed(offset: 0),
    );
    marks = decodeMarks(c.styles, c.text.length);
    expect(marks[5], TextMark.plain);
    expect(marks[6].color, 0xFFFF0000);
  });

  test('A style chosen without selection applies to new text only', () {
    final c = RichDiaryController(text: 'ab');
    c.selection = const TextSelection.collapsed(offset: 2);
    c.format((m) => m.withBold(true));
    c.value = const TextEditingValue(
      text: 'abc',
      selection: TextSelection.collapsed(offset: 3),
    );
    final marks = decodeMarks(c.styles, 3);
    expect(marks[1], TextMark.plain);
    expect(marks[2].bold, isTrue);
  });
}
