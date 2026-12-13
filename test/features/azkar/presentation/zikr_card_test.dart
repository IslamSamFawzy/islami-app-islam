import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islami/core/gen/fonts.gen.dart';
import 'package:islami/features/azkar/data/models/azkar_model.dart';
import 'package:islami/features/azkar/presentation/widgets/zikr_card.dart';

/// Placeholder words: tests type no Quran or hadith text.
void main() {
  final zikr = ZikrModel.fromJson({
    'number': 75,
    'parts': [
      {'text': 'نص من الكتاب'},
      {'quran': '2:255-255', 'text': 'نص الآية'},
    ],
    'count': 3,
    'instruction': '(ثلاثَ مرَّاتٍ)',
    'virtue': 'نص الفضل',
    'references': ['نص التخريج'],
    'eveningNotes': ['وإذا أمسى قال: نص المساء'],
    'glosses': [
      {'word': 'كلمة', 'meaning': 'معناها'},
    ],
  });

  Future<void> pump(WidgetTester tester, {required bool evening}) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ZikrCard(zikr: zikr, showEveningNotes: evening),
          ),
        ),
      ),
    );
  }

  test('the model reads every field', () {
    expect(zikr.number, 75);
    expect(zikr.parts[1].quran?.sura, 2);
    expect(zikr.parts[1].quran?.firstAyah, 255);
    expect(zikr.parts[0].isQuran, isFalse);
    expect(zikr.text, 'نص من الكتاب نص الآية');
    expect(zikr.glosses.single.meaning, 'معناها');
  });

  testWidgets('shows the virtue and the references under the dhikr', (
    tester,
  ) async {
    await pump(tester, evening: false);
    expect(find.text('فضله'), findsOneWidget);
    expect(find.text(zikr.virtue), findsOneWidget);
    expect(find.text('التخريج'), findsOneWidget);
    expect(find.text('نص التخريج'), findsOneWidget);
    expect(find.text('(ثلاثَ مرَّاتٍ)'), findsOneWidget);
    expect(find.text('كلمة: معناها'), findsOneWidget);
    expect(find.text('التكرار: ٣'), findsOneWidget);
    // The virtue's panel is below the dhikr.
    expect(
      tester.getTopLeft(find.text(zikr.virtue)).dy,
      greaterThan(tester.getBottomLeft(find.text('التكرار: ٣')).dy),
    );
  });

  testWidgets('the evening wording only in the evening', (tester) async {
    await pump(tester, evening: false);
    expect(find.text('وإذا أمسى قال: نص المساء'), findsNothing);
    await pump(tester, evening: true);
    expect(find.text('وإذا أمسى قال: نص المساء'), findsOneWidget);
  });

  testWidgets('a Quran passage is drawn in the Mushaf font', (tester) async {
    await pump(tester, evening: false);
    final rich = tester.widget<RichText>(
      find.descendant(
        of: find.byType(ZikrText),
        matching: find.byType(RichText),
      ),
    );
    // Text.rich wraps the card's span in one of its own.
    final root = (rich.text as TextSpan).children!.single as TextSpan;
    final spans = root.children!.cast<TextSpan>();
    expect(spans[0].style!.fontFamily, isNot(FontFamily.uthmanicHafs));
    expect(spans[1].style!.fontFamily, FontFamily.uthmanicHafs);
    expect(spans[1].text, '\nنص الآية');
  });

  testWidgets('no panel when the book gives neither', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ZikrCard(
            zikr: ZikrModel.fromJson({
              'parts': [
                {'text': 'نص'},
              ],
              'count': 1,
            }),
          ),
        ),
      ),
    );
    expect(find.text('فضله'), findsNothing);
    expect(find.text('التخريج'), findsNothing);
  });
}
