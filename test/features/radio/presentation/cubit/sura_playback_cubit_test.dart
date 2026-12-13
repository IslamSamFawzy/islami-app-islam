import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:islami/core/services/audio_player_service.dart';
import 'package:islami/core/services/connectivity_service.dart';
import 'package:islami/core/services/download_service.dart';
import 'package:islami/features/downloads/data/datasources/downloads_local_data_source.dart';
import 'package:islami/features/downloads/data/models/download_entry_model.dart';
import 'package:islami/features/downloads/data/repositories/downloads_repository_impl.dart';
import 'package:islami/features/downloads/domain/entities/download_key.dart';
import 'package:islami/features/downloads/domain/usecases/find_downloaded_file.dart';
import 'package:islami/features/radio/domain/entities/reciter.dart';
import 'package:islami/features/radio/presentation/cubit/sura_playback_cubit.dart';

import '../../../../helpers/fake_audio_player_service.dart';

class _FakeLocal implements DownloadsLocalDataSource {
  final Map<DownloadKey, DownloadEntryModel> entries = {};

  set entry(DownloadEntryModel e) =>
      entries[DownloadKey(reciterId: e.reciterId, suraId: e.suraId)] = e;

  @override
  DownloadEntryModel? get(DownloadKey key) => entries[key];

  @override
  List<DownloadEntryModel> getAll() => entries.values.toList();

  @override
  Future<void> put(DownloadEntryModel e) async {}

  @override
  Future<void> remove(DownloadKey key) async {}

  @override
  Future<void> removeReciter(String reciterId) async {}
}

class _FakeConnectivity implements ConnectivityService {
  bool connected;

  _FakeConnectivity(this.connected);

  @override
  Future<bool> get isConnected async => connected;

  @override
  Stream<bool> get onConnectivityChanged => const Stream.empty();
}

class _FakeDownloadService implements DownloadService {
  @override
  Stream<double> get progress => const Stream.empty();
  @override
  Future<String> download({
    required String url,
    required String reciterId,
    required String suraId,
  }) async => '';
  @override
  void cancel() {}
  @override
  Future<void> delete(String reciterId, String suraId) async {}
  @override
  Future<void> deleteReciter(String reciterId) async {}
  @override
  Future<int> fileSize(String reciterId, String suraId) async => 0;
  @override
  Future<bool> fileExists(String reciterId, String suraId) async => false;
  @override
  Future<bool> pathExists(String path) async => File(path).exists();
  @override
  Future<String> filePath(String reciterId, String suraId) async => '';
  @override
  Future<void> dispose() async {}
}

void main() {
  const reciter = Reciter(
    id: 1,
    name: 'Reciter',
    moshafServer: 'https://server/',
    surahList: [1, 2, 3],
  );

  late FakeAudioPlayerService audio;
  late _FakeLocal local;
  late _FakeDownloadService downloadService;
  late Directory dir;

  SuraPlaybackCubit build(bool connected) => SuraPlaybackCubit(
        reciter: reciter,
        audioPlayerService: audio,
        findDownloadedFile: FindDownloadedFile(
          DownloadsRepositoryImpl(
            localDataSource: local,
            downloadService: downloadService,
          ),
        ),
        connectivityService: _FakeConnectivity(connected),
      );

  /// Saves sura [sura] as a real file, so the repository finds it.
  Future<String> download(int sura) async {
    final file = File('${dir.path}/$sura.mp3');
    await file.writeAsString('audio');
    local.entry = DownloadEntryModel(
      reciterId: '1',
      reciterName: 'Reciter',
      suraId: '$sura',
      path: file.path,
      bytes: 5,
      downloadedAt: DateTime(2026),
    );
    return file.path;
  }

  setUp(() async {
    audio = FakeAudioPlayerService();
    local = _FakeLocal();
    downloadService = _FakeDownloadService();
    dir = await Directory.systemTemp.createTemp('sura_test');
  });

  tearDown(() => dir.delete(recursive: true));

  test('plays the local file when the sura is downloaded', () async {
    final path = await download(2);

    final cubit = build(false); // offline, but the file is local
    await cubit.toggle(2);

    expect(audio.played, [path]);
    expect(audio.queues.single.single.isFile, isTrue);
    await cubit.close();
  });

  test('online: queues every sura, local files where there are some',
      () async {
    final path = await download(3);

    final cubit = build(true);
    await cubit.toggle(2);

    final queue = audio.queues.single;
    expect(queue.map((t) => t.uri), [
      'https://server/001.mp3',
      'https://server/002.mp3',
      path,
    ]);
    expect(queue.map((t) => t.isFile), [false, false, true]);
    expect(audio.startIndexes.single, 1, reason: 'starts at the tapped sura');
    expect(queue[1].title, 'سورة البقرة');
    expect(queue[1].subtitle, 'Reciter');
    expect(cubit.state.currentSuraId, '2');
    await cubit.close();
  });

  test('offline: the queue holds only what is downloaded', () async {
    await download(1);
    final three = await download(3);

    final cubit = build(false);
    await cubit.toggle(3);

    expect(audio.queues.single.map((t) => t.tag), [
      'reciter_1#1',
      'reciter_1#3',
    ]);
    expect(audio.played, [three]);
    await cubit.close();
  });

  test('the highlight follows the queue as it moves on', () async {
    final cubit = build(true);
    await cubit.toggle(1);
    expect(cubit.state.currentSuraId, '1');

    audio.skipTo(1); // sura 1 ended, or Next on the notification
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.currentSuraId, '2');
    expect(cubit.state.isPlaying, isTrue);
    await cubit.close();
  });

  test('tapping the current sura pauses it rather than restarting', () async {
    final cubit = build(true);
    await cubit.toggle(2);
    await cubit.toggle(2);

    expect(audio.pauses, 1);
    expect(audio.queues, hasLength(1));
    await cubit.close();
  });

  test('closing the screen leaves the sura playing in the background',
      () async {
    final cubit = build(true);
    await cubit.toggle(2);
    await cubit.close();

    expect(audio.stops, 0);
    expect(audio.status.tag, 'reciter_1#2');
    expect(audio.isPlaying, isTrue);
  });

  test('shows a notice when not downloaded and offline', () async {
    final cubit = build(false);
    await cubit.toggle(2);

    expect(audio.queues, isEmpty);
    expect(cubit.state.notice.message, isNotEmpty);
    expect(cubit.state.notice.id, 1);
    await cubit.close();
  });

  test('says so when the adhan is playing, and starts nothing', () async {
    audio.outcome = PlayOutcome.blocked;
    final cubit = build(true);
    await cubit.toggle(2);

    expect(audio.queues, isEmpty);
    expect(cubit.state.notice.message, contains('adhan'));
    await cubit.close();
  });
}
