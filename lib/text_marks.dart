import 'dart:convert';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// تكبير كتابتك لأن خط البيكسل أصغر من الخط العادي بنفس الرقم.
const userFontScale = 1.2;

List<FontVariation> userWeight(bool bold) => [
  FontVariation('wght', bold ? 800 : 450),
];

/// تنسيق حرف واحد. القيمة null تعني: استخدم تنسيق المذكرة الأساسي.
class TextMark {
  const TextMark({
    this.color,
    this.size,
    this.bold,
    this.italic = false,
    this.underline = false,
    this.highlight,
  });

  static const plain = TextMark();

  final int? color;
  final double? size;
  final bool? bold;
  final bool italic;
  final bool underline;
  final int? highlight;

  TextMark withColor(int value) =>
      TextMark(
        color: value,
        size: size,
        bold: bold,
        italic: italic,
        underline: underline,
        highlight: highlight,
      );

  TextMark withSize(double value) => TextMark(
    color: color,
    size: value,
    bold: bold,
    italic: italic,
    underline: underline,
    highlight: highlight,
  );

  TextMark withBold(bool value) => TextMark(
    color: color,
    size: size,
    bold: value,
    italic: italic,
    underline: underline,
    highlight: highlight,
  );

  TextMark withItalic(bool value) => TextMark(
    color: color,
    size: size,
    bold: bold,
    italic: value,
    underline: underline,
    highlight: highlight,
  );

  TextMark withUnderline(bool value) => TextMark(
    color: color,
    size: size,
    bold: bold,
    italic: italic,
    underline: value,
    highlight: highlight,
  );

  /// null يزيل التظليل.
  TextMark withHighlight(int? value) => TextMark(
    color: color,
    size: size,
    bold: bold,
    italic: italic,
    underline: underline,
    highlight: value,
  );

  TextStyle applyTo(TextStyle base) {
    final textColor = color;
    final background = highlight;
    final heavy = bold;
    return base.copyWith(
      color: textColor == null ? null : Color(textColor),
      fontSize: size == null ? null : size! * userFontScale,
      fontVariations: heavy == null ? null : userWeight(heavy),
      fontWeight: heavy == null
          ? null
          : (heavy ? FontWeight.bold : FontWeight.normal),
      fontStyle: italic ? FontStyle.italic : null,
      decoration: underline ? TextDecoration.underline : null,
      backgroundColor: background == null
          ? null
          : Color(background).withValues(alpha: 0.35),
    );
  }

  Map<String, Object> toMap() => {
    'c': ?color,
    's': ?size,
    'b': ?bold,
    if (italic) 'i': true,
    if (underline) 'u': true,
    'h': ?highlight,
  };

  factory TextMark.fromMap(Map<String, dynamic> map) => TextMark(
    color: map['c'] as int?,
    size: (map['s'] as num?)?.toDouble(),
    bold: map['b'] as bool?,
    italic: map['i'] == true,
    underline: map['u'] == true,
    highlight: map['h'] as int?,
  );

  @override
  bool operator ==(Object other) =>
      other is TextMark &&
      other.color == color &&
      other.size == size &&
      other.bold == bold &&
      other.italic == italic &&
      other.underline == underline &&
      other.highlight == highlight;

  @override
  int get hashCode =>
      Object.hash(color, size, bold, italic, underline, highlight);
}

/// يحفظ التنسيق على شكل مقاطع: عدد الأحرف ثم تنسيقها.
String? encodeMarks(List<TextMark> marks) {
  if (marks.every((m) => m == TextMark.plain)) return null;
  final runs = <Map<String, Object>>[];
  var start = 0;
  for (var i = 1; i <= marks.length; i++) {
    if (i < marks.length && marks[i] == marks[start]) continue;
    runs.add({'n': i - start, ...marks[start].toMap()});
    start = i;
  }
  return jsonEncode(runs);
}

List<TextMark> decodeMarks(String? raw, int length) {
  final marks = List<TextMark>.filled(length, TextMark.plain, growable: true);
  if (raw == null) return marks;
  try {
    var index = 0;
    for (final item in jsonDecode(raw) as List<dynamic>) {
      final map = item as Map<String, dynamic>;
      final mark = TextMark.fromMap(map);
      for (var n = map['n'] as int; n > 0 && index < length; n--) {
        marks[index++] = mark;
      }
    }
  } catch (_) {
    // تنسيق تالف: يبقى النص نفسه سليمًا.
  }
  return marks;
}

/// يحرّك التنسيق مع النص عند الكتابة أو الحذف أو اللصق.
List<TextMark> shiftMarks({
  required List<TextMark> marks,
  required String oldText,
  required String newText,
  required int cursor,
  TextMark? typing,
}) {
  final added = newText.length - oldText.length;
  final common = math.min(oldText.length, newText.length);
  var prefix = 0;
  var suffix = 0;

  final cursorValid = cursor >= 0 && cursor <= newText.length;
  if (cursorValid &&
      added > 0 &&
      cursor >= added &&
      newText.startsWith(oldText.substring(0, cursor - added)) &&
      newText.substring(cursor) == oldText.substring(cursor - added)) {
    // إدراج عند المؤشر.
    prefix = cursor - added;
    suffix = newText.length - cursor;
  } else if (cursorValid &&
      added < 0 &&
      oldText.startsWith(newText.substring(0, cursor)) &&
      oldText.substring(cursor - added) == newText.substring(cursor)) {
    // حذف عند المؤشر.
    prefix = cursor;
    suffix = newText.length - cursor;
  } else {
    while (prefix < common && oldText[prefix] == newText[prefix]) {
      prefix++;
    }
    while (suffix < common - prefix &&
        oldText[oldText.length - 1 - suffix] ==
            newText[newText.length - 1 - suffix]) {
      suffix++;
    }
  }

  final removed = oldText.length - prefix - suffix;
  var inherited = TextMark.plain;
  if (removed > 0) {
    inherited = marks[prefix];
  } else if (prefix > 0) {
    inherited = marks[prefix - 1];
  } else if (marks.isNotEmpty) {
    inherited = marks.first;
  }
  return [
    ...marks.take(prefix),
    ...List.filled(newText.length - prefix - suffix, typing ?? inherited),
    ...marks.skip(oldText.length - suffix),
  ];
}

/// متحكم نص يلوّن وينسّق كل جزء على حدة.
class RichDiaryController extends TextEditingController {
  RichDiaryController({required String text, String? styles})
    : _marks = decodeMarks(styles, text.length),
      super(text: text);

  List<TextMark> _marks;

  /// تنسيق اختير دون تحديد، ويطبَّق على ما سيُكتب بعده.
  TextMark? _typing;
  int _typingAt = -1;

  String? get styles => encodeMarks(_marks);

  bool get hasSelection => selection.isValid && !selection.isCollapsed;

  TextMark _markAt(int index) => index >= 0 && index < _marks.length
      ? _marks[index]
      : TextMark.plain;

  /// التنسيق الظاهر في شريط الأدوات.
  TextMark get current {
    if (hasSelection) return _markAt(selection.start);
    final typing = _typing;
    if (typing != null) return typing;
    if (!selection.isValid) return TextMark.plain;
    return _markAt(selection.start > 0 ? selection.start - 1 : 0);
  }

  /// يغيّر الجزء المحدد فقط، أو الكتابة القادمة إن لم يوجد تحديد.
  void format(TextMark Function(TextMark mark) change) {
    if (hasSelection) {
      for (var i = selection.start; i < selection.end; i++) {
        if (i < _marks.length) _marks[i] = change(_marks[i]);
      }
    } else {
      _typing = change(current);
      _typingAt = selection.isValid ? selection.start : -1;
    }
    notifyListeners();
  }

  @override
  set value(TextEditingValue newValue) {
    if (newValue.text != value.text) {
      _marks = shiftMarks(
        marks: _marks,
        oldText: value.text,
        newText: newValue.text,
        cursor: newValue.selection.isValid ? newValue.selection.end : -1,
        typing: _typing,
      );
      _typing = null;
    } else if (!newValue.selection.isCollapsed ||
        newValue.selection.start != _typingAt) {
      _typing = null;
    }
    super.value = newValue;
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final base = style ?? const TextStyle();
    final composing = withComposing && value.isComposingRangeValid
        ? value.composing
        : TextRange.empty;
    bool isComposing(int i) =>
        composing.isValid && i >= composing.start && i < composing.end;

    final spans = <TextSpan>[];
    var start = 0;
    for (var i = 1; i <= text.length; i++) {
      if (i < text.length) {
        // لا نقسم رمزًا تعبيريًا مكوّنًا من وحدتين.
        final unit = text.codeUnitAt(i);
        if (unit >= 0xDC00 && unit <= 0xDFFF) continue;
        if (_markAt(i) == _markAt(start) &&
            isComposing(i) == isComposing(start)) {
          continue;
        }
      }
      var spanStyle = _markAt(start).applyTo(base);
      if (isComposing(start)) {
        spanStyle = spanStyle.copyWith(decoration: TextDecoration.underline);
      }
      spans.add(TextSpan(text: text.substring(start, i), style: spanStyle));
      start = i;
    }
    return TextSpan(style: base, children: spans);
  }
}
