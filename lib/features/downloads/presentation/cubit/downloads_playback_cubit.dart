import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/sura_names.dart';
import '../../../../core/presentation/playback_controller.dart';
import '../../../../core/presentation/ui_notice.dart';
import '../../../../core/services/audio_player_service.dart';
import '../../domain/entities/download_entry.dart';
import '../../domain/entities/download_key.dart';
import '../../domain/usecases/find_downloaded_file.dart';
import '../bloc/downloads_bloc.dart';

part 'downloads_playback_state.dart';

/// Plays already-downloaded suras straight from the Downloads screen.
///
/// Deliberately separate from `SuraPlaybackCubit`, which is scoped to one
/// reciter and builds stream URLs — here every entry is a local file from any
/// reciter, so it just plays a [DownloadEntry] by its path. Because
/// [AudioPlayerService] is a single app-wide player, starting playback here
/// stops whatever was playing elsewhere (and vice-versa). A tap queues that
/// reciter's saved suras, so playback carries on through them offline.
class DownloadsPlaybackCubit extends Cubit<DownloadsPlaybackState> {
  final AudioPlayerService audioPlayerService;
  final FindDownloadedFile findDownloadedFile;

  /// Used only to drop a stale index entry via the existing reconcile path.
  final DownloadsBloc downloadsBloc;

  late final PlaybackController _playback;
  StreamSubscription<PlaybackStatus>? _sub;

  DownloadsPlaybackCubit({
    required this.audioPlayerService,
    required this.findDownloadedFile,
    required this.downloadsBloc,
  }) : super(const DownloadsPlaybackState()) {
    _playback = PlaybackController(
      audioPlayerService: audioPlayerService,
      owner: 'downloads',
    );
    _sub = _playback.statusStream.listen((status) {
      if (isClosed) return;
      final id = status.currentId;
      emit(
        state.copyWith(
          currentKey: id.isEmpty ? null : DownloadKey.parse(id),
          clearCurrentKey: id.isEmpty,
          isPlaying: status.isPlaying,
        ),
      );
    });
  }

  Future<void> toggle(DownloadEntry entry) async {
    final id = entry.key.toString();

    // Tapping the current entry toggles pause/resume.
    if (_playback.isCurrent(id)) return _tell(await _playback.togglePause());

    // The file may have been deleted outside the app since the index was built.
    final downloaded = await findDownloadedFile(entry.key);
    final path = downloaded.getOrElse(() => null);
    if (path == null) {
      emit(
        state.copyWith(
          notice: state.notice.next('This download is missing and was removed.'),
        ),
      );
      // Reuse the startup reconciliation to drop the stale entry — don't
      // duplicate the file-check/remove logic that DownloadsBloc already owns.
      downloadsBloc.add(const LoadDownloadsEvent());
      return;
    }

    final queue = await _queueAround(entry, path);
    _tell(await _playback.toggle(
      queue,
      index: queue.indexWhere((item) => item.id == id),
    ));
  }

  /// The reciter's downloaded suras in sura order — all on the device, so the
  /// queue plays through with no connection. A file that has gone missing is
  /// left out (the next load of the index drops it).
  Future<List<PlaybackItem>> _queueAround(
    DownloadEntry tapped,
    String tappedPath,
  ) async {
    final entries = downloadsBloc.state.entriesForReciter(tapped.reciterId)
      ..sort((a, b) => _suraNumber(a).compareTo(_suraNumber(b)));
    if (!entries.any((e) => e.key == tapped.key)) entries.add(tapped);

    final queue = <PlaybackItem>[];
    for (final entry in entries) {
      final path = entry.key == tapped.key
          ? tappedPath
          : (await findDownloadedFile(entry.key)).getOrElse(() => null);
      if (path == null) continue;
      final sura = _suraNumber(entry);
      queue.add(PlaybackItem(
        id: entry.key.toString(),
        title: sura > 0 ? SuraNames.audioTitle(sura) : 'سورة ${entry.suraId}',
        subtitle: entry.reciterName,
        uri: path,
        isFile: true,
      ));
    }
    return queue;
  }

  static int _suraNumber(DownloadEntry entry) =>
      int.tryParse(entry.suraId) ?? 0;

  void _tell(PlayOutcome outcome) {
    final message = outcome.message;
    if (message != null && !isClosed) {
      emit(state.copyWith(notice: state.notice.next(message)));
    }
  }

  /// Stops playback if [entry] is the one playing — call before deleting it so
  /// the player never holds a deleted file.
  Future<void> stopIfCurrent(DownloadEntry entry) async {
    await _playback.stopWhere((id) => id == entry.key.toString());
  }

  /// Stops playback if the current entry belongs to [reciterId] (used before a
  /// "delete all for this reciter").
  Future<void> stopIfReciter(String reciterId) async {
    await _playback.stopWhere(
      (id) => DownloadKey.parse(id).reciterId == reciterId,
    );
  }

  @override
  Future<void> close() {
    _sub?.cancel();
    // Leaving Downloads leaves the audio playing in the background.
    return super.close();
  }
}
