import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islami/features/quran/domain/entities/mushaf_page.dart';
import 'package:islami/features/quran/presentation/widgets/mushaf_page_layout.dart';

void main() {
  group('MushafPageLayout.fit', () {
    test('a phone: the page\'s widest line fills the width', () {
      final layout = MushafPageLayout.fit(
        widthInEm: 16,
        size: const Size(336, 560),
      );
      expect(layout.fontSize, 336 / 16);
      expect(layout.textWidth, 336);
      expect(layout.lineHeight, 560 / 15);
    });

    test('a narrow page is drawn larger than a wide one', () {
      const size = Size(400, 750);
      final narrow = MushafPageLayout.fit(widthInEm: 14, size: size);
      final wide = MushafPageLayout.fit(widthInEm: 21, size: size);
      expect(narrow.fontSize, greaterThan(wide.fontSize));
      expect(narrow.textWidth, wide.textWidth);
    });

    test('a short, wide box keeps the words inside their line slots and '
        'narrows the text block instead of opening the gaps', () {
      final layout = MushafPageLayout.fit(
        widthInEm: 17,
        size: const Size(1200, 700),
      );
      final slot = 700 / 15;
      expect(layout.fontSize, closeTo(slot.floorToDouble() / 1.6, 1e-9));
      expect(layout.fontSize * MushafPageLayout.lineHeightInEm,
          lessThanOrEqualTo(slot + 1e-9));
      expect(layout.textWidth, closeTo(layout.fontSize * 17, 1e-9));
      expect(layout.textWidth, lessThan(1200));
    });

    test('an unbounded height gives each line room for its marks', () {
      final layout = MushafPageLayout.fit(
        widthInEm: 20,
        size: const Size(400, double.infinity),
      );
      expect(layout.fontSize, 20);
      expect(layout.lineHeight, 44);
    });
  });

  test('a page with no justified line gets the typical width', () {
    const page = MushafPage(
      number: 1,
      juz: 1,
      hizb: 1,
      quarter: 1,
      lines: [
        AyahLine([
          MushafWord(
            sura: 1,
            ayah: 1,
            index: 0,
            text: 'x',
            separator: '',
            kind: MushafWordKind.word,
          ),
        ], centered: true),
      ],
    );
    expect(
      MushafPageMetrics.widthInEm(page, fontFamily: 'UthmanicHafs'),
      MushafPageLayout.typicalWidthInEm,
    );
  });
}
