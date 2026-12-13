import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islami/core/theme/app_colors.dart';
import 'package:islami/features/quran/data/datasources/mushaf_local_data_source.dart';
import 'package:islami/features/quran/data/repositories/mushaf_repository_impl.dart';
import 'package:islami/features/quran/presentation/widgets/mushaf_page_widget.dart';

void main() {
  // Writes PNGs of the pages to $OUT (docs/quran/spacing/README.md).
  final out = Platform.environment['OUT'];
  if (out == null) return;
  setUpAll(() async {
    for (final (family, file) in [
      ('UthmanicHafs', 'assets/fonts/uthmanic_hafs_v20.ttf'),
      ('SurahName', 'assets/fonts/surah-name-v4.ttf'),
    ]) {
      final bytes = File(file).readAsBytesSync();
      await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });
  // Page box = screen minus the reader's chrome (app bar, margins, page number).
  const sizes = {'360dp': Size(336, 560), 'phone-xl': Size(424, 790), 'tablet': Size(776, 1090)};
  for (final entry in sizes.entries) {
    for (final p in [1, 2, 3, 50, 187, 293, 377, 582, 604]) {
      testWidgets('${entry.key} page $p', (tester) async {
        final repo = MushafRepositoryImpl(localDataSource: MushafLocalDataSourceImpl());
        final page = (await tester.runAsync(() => repo.getPage(p)))!.getOrElse(() => throw 'x');
        final s = entry.value;
        tester.view..physicalSize = s * 2..devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        final key = GlobalKey();
        await tester.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          home: RepaintBoundary(
            key: key,
            child: Material(
              color: AppColors.backgroundColor,
              child: SizedBox(width: s.width, height: s.height,
                child: MushafPageWidget(page: page, onAyahTap: (_) {})),
            ),
          ),
        ));
        await tester.runAsync(() async {
          final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          File('$out/${entry.key}-p${p.toString().padLeft(3, '0')}.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(bytes!.buffer.asUint8List());
        });
      });
    }
  }
}
