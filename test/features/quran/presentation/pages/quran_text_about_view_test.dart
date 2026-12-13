import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islami/core/widgets/waqf_credit.dart';
import 'package:islami/features/quran/presentation/pages/quran_text_about_view.dart';

void main() {
  testWidgets('credits the text, the layout and the data, with links', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: QuranTextAboutView()));

    expect(find.textContaining('King Fahd Glorious Quran'), findsOneWidget);
    expect(find.textContaining('Quranic Universal Library'), findsOneWidget);
    expect(find.textContaining('Tanzil'), findsOneWidget);
    for (final link in [
      'https://qurancomplex.gov.sa',
      'https://qul.tarteel.ai',
      'https://tanzil.net',
      'https://ketabonline.com/ar/books/3969',
    ]) {
      await tester.scrollUntilVisible(
        find.text(link),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(link), findsOneWidget);
    }
  });

  testWidgets('credits Hisn al-Muslim with «وقف لله تعالى»', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: QuranTextAboutView()));

    expect(find.text('About the texts'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text(WaqfCredit.edition),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text(WaqfCredit.waqf), findsOneWidget);
    expect(find.text(WaqfCredit.credit), findsOneWidget);
  });
}
