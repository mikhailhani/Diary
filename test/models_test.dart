import 'package:flutter_test/flutter_test.dart';

import 'package:diary/models.dart';

void main() {
  test('Old entries are read and bad ones are skipped', () {
    final result = parseLegacyEntries(
      '[{"id":"1","title":"a","content":"b","mood":null,'
      '"date":"2026-11-01T10:00:00.000"},{"id":2}]',
    );
    expect(result.entries.single.content, 'b');
    expect(result.skipped, 1);
    expect(() => parseLegacyEntries('broken'), throwsFormatException);
  });

  test('Entry, image and stroke survive a database round trip', () {
    final entry = DiaryEntry.create()
      ..title = 'عنوان'
      ..bold = true;
    expect(DiaryEntry.fromRow(entry.toRow()).title, 'عنوان');
    expect(DiaryEntry.fromRow(entry.toRow()).bold, isTrue);

    final image = DiaryImage(id: 'i', file: 'i.jpg', aspect: 2, width: 200);
    expect(image.height, 100);
    expect(DiaryImage.fromRow(image.toRow(entry.id, 0)).width, 200);

    final stroke = Stroke(
      tool: DrawTool.arrow,
      color: 0xFFFFFFFF,
      size: 4,
      points: const [Offset(1, 2), Offset(30, 40)],
    );
    final copy = Stroke.fromRow(stroke.toRow(entry.id, 0));
    expect(copy.tool, DrawTool.arrow);
    expect(copy.points, stroke.points);
  });

  test('Arabic search ignores letter variants', () {
    expect(searchNormalize('أُمْنِيَّة'), searchNormalize('امنيه'));
  });
}
