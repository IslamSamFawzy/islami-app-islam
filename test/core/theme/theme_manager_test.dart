import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islami/core/theme/app_system_ui.dart';
import 'package:islami/core/theme/theme_manager.dart';

void main() {
  final theme = ThemeManager.darkTheme();

  test('the theme-level font family reaches every text style', () {
    final styles = [
      theme.textTheme.headlineSmall,
      theme.textTheme.headlineLarge,
      theme.textTheme.titleLarge,
      theme.textTheme.bodyLarge,
      theme.textTheme.bodyMedium,
    ];

    for (final style in styles) {
      expect(style!.fontFamily, 'Janna');
    }
  });

  testWidgets('bottom navigation labels render in Janna as well',
      (tester) async {
    // The label style no longer names the family; it inherits it from the
    // ambient text theme. This is the check that it really does.
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          bottomNavigationBar: BottomNavigationBar(
            items: const [
              BottomNavigationBarItem(icon: Icon(Icons.book), label: 'Quran'),
              BottomNavigationBarItem(icon: Icon(Icons.radio), label: 'Radio'),
            ],
          ),
        ),
      ),
    );

    final label = tester.widget<RichText>(
      find.descendant(of: find.text('Quran'), matching: find.byType(RichText)),
    );
    expect(label.text.style!.fontFamily, 'Janna');
  });

  // Android 15 deprecates Window.setStatusBarColor, setNavigationBarColor and
  // setNavigationBarDividerColor; the engine calls each only when the style
  // carries that colour, so ours carries none.
  test('the system UI style sets no bar colours', () {
    const style = AppSystemUi.style;
    expect(style.statusBarColor, isNull);
    expect(style.systemNavigationBarColor, isNull);
    expect(style.systemNavigationBarDividerColor, isNull);
    expect(style.statusBarIconBrightness, Brightness.light);
    expect(style.systemNavigationBarIconBrightness, Brightness.light);
  });

  testWidgets('an AppBar sends that style, not its coloured default',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(appBar: AppBar(title: const Text('Settings'))),
      ),
    );

    final region = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
      ),
    );
    expect(region.value, AppSystemUi.style);
    expect(region.value.statusBarColor, isNull);
  });
}
