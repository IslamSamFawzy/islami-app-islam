import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islami/core/services/audio_player_service.dart';
import 'package:islami/features/player/presentation/cubit/now_playing_cubit.dart';
import 'package:islami/features/player/presentation/cubit/player_progress_cubit.dart';
import 'package:islami/features/player/presentation/pages/player_view.dart';
import 'package:islami/features/player/presentation/widgets/mini_player.dart';

import '../../../helpers/fake_audio_player_service.dart';

AudioTrack _sura(int n, {bool file = false}) => AudioTrack(
      tag: 'reciter_1#$n',
      title: 'Sura $n',
      subtitle: 'Reciter',
      uri: file ? '/data/$n.mp3' : 'https://x/$n.mp3',
      isFile: file,
    );

void main() {
  late FakeAudioPlayerService audio;

  setUp(() => audio = FakeAudioPlayerService());

  group('mini-player', () {
    Future<void> pumpMini(WidgetTester tester) {
      return tester.pumpWidget(MaterialApp(
        routes: {
          PlayerView.routeName: (_) => const Text('full player'),
        },
        home: Scaffold(
          bottomNavigationBar: BlocProvider(
            create: (_) => NowPlayingCubit(audioPlayerService: audio),
            child: const MiniPlayerBar(),
          ),
        ),
      ));
    }

    testWidgets('takes no room while nothing plays', (tester) async {
      await pumpMini(tester);
      expect(find.byKey(const Key('mini-player')), findsNothing);
    });

    testWidgets('shows whatever plays, whoever started it', (tester) async {
      await pumpMini(tester);
      await audio.playQueue([_sura(1), _sura(2)]);
      await tester.pump();

      expect(find.byKey(const Key('mini-player')), findsOneWidget);
      expect(find.text('Sura 1'), findsOneWidget);
      expect(find.text('Reciter'), findsOneWidget);
      expect(find.byTooltip('Pause'), findsOneWidget);
      expect(find.byTooltip('Next'), findsOneWidget);

      await tester.tap(find.byTooltip('Next'));
      await tester.pump();
      expect(find.text('Sura 2'), findsOneWidget);
      expect(find.byTooltip('Next'), findsNothing, reason: 'end of the queue');
    });

    testWidgets('play/pause and stop', (tester) async {
      await pumpMini(tester);
      await audio.playQueue([_sura(1)]);
      await tester.pump();

      await tester.tap(find.byTooltip('Pause'));
      await tester.pump();
      expect(audio.pauses, 1);
      expect(find.byTooltip('Play'), findsOneWidget);

      await tester.tap(find.byTooltip('Stop'));
      await tester.pump();
      expect(audio.stops, 1);
      expect(find.byKey(const Key('mini-player')), findsNothing);
    });

    testWidgets('says why it will not resume during the adhan',
        (tester) async {
      await pumpMini(tester);
      await audio.playQueue([_sura(1)]);
      await audio.pause();
      audio.outcome = PlayOutcome.blocked;
      await tester.pump();

      await tester.tap(find.byTooltip('Play'));
      await tester.pump();

      expect(find.textContaining('adhan'), findsOneWidget);
      expect(audio.isPlaying, isFalse);
    });

    testWidgets('a tap opens the full player', (tester) async {
      await pumpMini(tester);
      await audio.playQueue([_sura(1)]);
      await tester.pump();

      await tester.tap(find.text('Sura 1'));
      await tester.pumpAndSettle();
      expect(find.text('full player'), findsOneWidget);
    });
  });

  group('full player', () {
    Future<void> pumpPlayer(WidgetTester tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => MultiBlocProvider(
                providers: [
                  BlocProvider(
                    create: (_) => NowPlayingCubit(audioPlayerService: audio),
                  ),
                  BlocProvider(
                    create: (_) =>
                        PlayerProgressCubit(audioPlayerService: audio),
                  ),
                ],
                child: const PlayerBody(),
              ),
            )),
            child: const Text('open'),
          ),
        ),
      ));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    testWidgets('the track, a seek bar, the controls and the queue',
        (tester) async {
      await audio.playQueue([_sura(1), _sura(2, file: true), _sura(3)],
          index: 1);
      await pumpPlayer(tester);

      expect(find.byKey(const Key('player-title')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('player-title'))).data,
        'Sura 2',
      );
      expect(find.byKey(const Key('player-seek')), findsOneWidget);
      for (final control in ['Previous', 'Pause', 'Next', 'Stop']) {
        expect(find.byTooltip(control), findsOneWidget, reason: control);
      }
      // The queue, with the downloaded one marked.
      expect(find.descendant(
        of: find.byKey(const Key('player-queue')),
        matching: find.text('Sura 3'),
      ), findsOneWidget);
      expect(find.byIcon(Icons.download_done), findsOneWidget);

      await tester.tap(find.byTooltip('Previous'));
      expect(audio.previouses, 1);

      await tester.tap(find.descendant(
        of: find.byKey(const Key('player-queue')),
        matching: find.text('Sura 3'),
      ));
      await tester.pump();
      expect(audio.status.index, 2);
      expect(
        tester.widget<Text>(find.byKey(const Key('player-title'))).data,
        'Sura 3',
      );
    });

    testWidgets('a live station: no seek bar, no skipping', (tester) async {
      await audio.playQueue(const [
        AudioTrack(tag: 'radio#1', title: 'Station', uri: 'u', isLive: true),
      ]);
      await pumpPlayer(tester);

      expect(find.text('LIVE'), findsOneWidget);
      expect(find.byKey(const Key('player-seek')), findsNothing);
      expect(find.byTooltip('Next'), findsNothing);
      expect(find.byTooltip('Previous'), findsNothing);
    });

    testWidgets('closes itself when playback stops', (tester) async {
      await audio.playQueue([_sura(1)]);
      await pumpPlayer(tester);

      await tester.tap(find.byTooltip('Stop'));
      await tester.pumpAndSettle();

      expect(audio.stops, 1);
      expect(find.text('open'), findsOneWidget);
    });
  });
}
