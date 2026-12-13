import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islami/core/di/service_locator.dart';
import 'package:islami/core/widgets/waqf_credit.dart';
import 'package:islami/features/azkar/data/datasources/azkar_local_data_source.dart';
import 'package:islami/features/azkar/data/repositories/azkar_repository_impl.dart';
import 'package:islami/features/azkar/domain/entities/azkar.dart';
import 'package:islami/features/azkar/domain/usecases/get_azkar.dart';
import 'package:islami/features/azkar/presentation/bloc/azkar_bloc.dart';
import 'package:islami/features/azkar/presentation/pages/azkar_view.dart';

/// Both azkar screens end with the credit Hisn al-Muslim asks for, under the
/// real chapter (the shipped assets, not typed text).
void main() {
  setUp(() {
    sl.registerFactory(
      () => AzkarBloc(
        getAzkar: GetAzkar(
          AzkarRepositoryImpl(localDataSource: AzkarLocalDataSourceImpl()),
        ),
      ),
    );
  });

  tearDown(sl.reset);

  for (final type in AzkarType.values) {
    testWidgets('the ${type.name} azkar end with «وقف لله تعالى»', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          onGenerateRoute: (_) => MaterialPageRoute(
            settings: RouteSettings(name: AzkarView.routeName, arguments: type),
            builder: (_) => const AzkarView(),
          ),
        ),
      );
      // The assets load off the test's fake clock.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text(WaqfCredit.waqf),
        600,
        scrollable: find.byType(Scrollable).first,
        maxScrolls: 200,
      );

      expect(find.text(WaqfCredit.waqf), findsOneWidget);
      expect(find.text(WaqfCredit.credit), findsOneWidget);
      expect(find.text(WaqfCredit.edition), findsOneWidget);
      expect(find.textContaining('الباب ٢٧'), findsOneWidget);
    });
  }
}
