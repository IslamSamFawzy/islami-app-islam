import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islami/core/theme/app_system_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('asks for portrait and edge to edge without waiting for an answer',
      () {
    // As when the media session starts the app with no activity: the engine
    // never answers.
    final calls = <MethodCall>[];
    final never = Completer<Object?>();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) {
      calls.add(call);
      return never.future;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));

    AppSystemUi.apply(); // returns: nothing is awaited

    expect(calls.map((c) => c.method), [
      'SystemChrome.setPreferredOrientations',
      'SystemChrome.setEnabledSystemUIMode',
    ]);
    expect(calls.first.arguments, [
      'DeviceOrientation.portraitUp',
      'DeviceOrientation.portraitDown',
    ]);
    expect(calls.last.arguments, 'SystemUiMode.edgeToEdge');
  });
}
