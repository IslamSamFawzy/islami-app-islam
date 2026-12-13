import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:islami/features/azkar/data/datasources/azkar_local_data_source.dart';
import 'package:islami/features/azkar/domain/entities/azkar.dart';
import 'package:islami/features/quran/data/datasources/mushaf_local_data_source.dart';
import 'package:islami/features/quran/data/repositories/mushaf_repository_impl.dart';
import 'package:islami/features/quran/domain/entities/ayah_ref.dart';
import 'package:islami/features/quran/domain/usecases/get_ayah_text.dart';

/// The morning and evening azkar as the app loads them: Hisn al-Muslim,
/// chapter 27 (tool/azkar_source/SOURCE.md).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AzkarCollection morning;
  late AzkarCollection evening;

  setUpAll(() async {
    final source = AzkarLocalDataSourceImpl();
    morning = await source.getAzkar(AzkarType.morning);
    evening = await source.getAzkar(AzkarType.evening);
  });

  test('every dhikr of the chapter, in the book\'s order', () {
    final chapter = [for (var n = 75; n <= 98; n++) n];
    expect([for (final z in morning.azkar) z.number],
        [for (final n in chapter) if (n != 97) n]);
    expect([for (final z in evening.azkar) z.number],
        [for (final n in chapter) if (n < 93 || n > 95) n]);
    expect(morning.azkar, hasLength(23));
    expect(evening.azkar, hasLength(21));
    expect(morning.title, 'أذكار الصباح');
    expect(evening.title, 'أذكار المساء');
  });

  test('each has its count and references, and a virtue where the book '
      'gives one', () {
    const counts = {76: 3, 80: 4, 83: 7, 91: 100, 92: 10, 93: 100, 98: 10};
    const withVirtue = {75, 76, 79, 80, 81, 83, 86, 87, 91, 93, 97, 98};
    for (final z in [...morning.azkar, ...evening.azkar]) {
      expect(z.references, isNotEmpty, reason: '${z.number}');
      expect(z.virtue.isNotEmpty, withVirtue.contains(z.number),
          reason: '${z.number}');
      if (counts.containsKey(z.number)) {
        expect(z.count, counts[z.number], reason: '${z.number}');
      }
    }
    // Compared without diacritics: tests type no vowelled text.
    String bare(String? s) => (s ?? '').replaceAll(RegExp('[\u064B-\u0652]'), '');
    expect(bare(morning.preface?.text), startsWith('الحمد لله وحده'));
    expect(evening.preface, morning.preface);
    expect(bare(morning.source?.book), contains('حصن المسلم'));
  });

  test('the evening wording shows in the evening only', () {
    expect(morning.azkar.expand((z) => z.eveningNotes), isEmpty);
    final notes = evening.azkar.expand((z) => z.eveningNotes).toList();
    expect(notes, hasLength(8));
    expect(notes, everyElement(startsWith('وإذا أمسى')));
  });

  test('every Quran passage is the Mushaf\'s own text of its ayat', () async {
    final getAyahText = GetAyahText(
      MushafRepositoryImpl(localDataSource: MushafLocalDataSourceImpl()),
    );
    final passages = [
      for (final z in [...morning.azkar, ...evening.azkar])
        for (final p in z.parts)
          if (p.isQuran) p,
    ];
    // Ayat al-Kursi, al-Ikhlas, al-Falaq and an-Nas, in both lists.
    expect(passages, hasLength(8));
    for (final p in passages) {
      final q = p.quran!;
      final ayat = <String>[];
      for (var a = q.firstAyah; a <= q.lastAyah; a++) {
        final text = await getAyahText(AyahRef(q.sura, a));
        ayat.add(text.getOrElse(() => fail('${q.sura}:$a')));
      }
      expect(p.text, ayat.join(' '), reason: '${q.sura}:${q.firstAyah}');
    }
  });

  test('tool/verify_azkar_assets.py proves the assets against the source',
      () async {
    final ProcessResult result;
    try {
      result = await Process.run(
        'python',
        ['tool/verify_azkar_assets.py'],
        environment: {'PYTHONIOENCODING': 'utf-8'},
        stdoutEncoding: const SystemEncoding(),
      );
    } on ProcessException {
      markTestSkipped('python is not installed');
      return;
    }
    expect(result.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
    expect(result.stdout as String,
        contains('chapter: 24 azkar (75-98); morning 23, evening 21'));
  }, timeout: const Timeout(Duration(minutes: 2)));
}
