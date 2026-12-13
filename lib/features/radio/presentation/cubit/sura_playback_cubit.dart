import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/sura_names.dart';
import '../../../../core/presentation/playback_controller.dart';
import '../../../../core/presentation/ui_notice.dart';
import '../../../../core/services/audio_player_service.dart';
import '../../../../core/services/connectivity_service.dart';
import '../../../downloads/domain/entities/download_key.dart';
import '../../../downloads/domain/usecases/find_downloaded_file.dart';
import '../../domain/entities/reciter.dart';

part 'sura_playback_state.dart';

/// Plays a reciter's suras, preferring a downloaded file so a saved sura plays
/// even in airplane mode; otherwise it streams (when online). A tap queues all
/// the reciter's suras and starts at that one, so playback carries on to the
/// next sura and the notification can skip back — offline, only through the
/// downloaded ones. Scoped to the reciter sura screen, but
/// the audio is not: it keeps playing after the screen closes.
class SuraPlaybackCubit extends Cubit<SuraPlaybackState> {
  final Reciter reciter;
  final AudioPlayerService audioPlayerService;
  final FindDownloadedFile findDownloadedFile;
  final ConnectivityService connectivityService;

  late final PlaybackController _playback;
  StreamSubscription<PlaybackStatus>? _sub;

  SuraPlaybackCubit({
    required this.reciter,
    required this.audioPlayerService,
    required this.findDownloadedFile,
    required this.connectivityService,
  }) : super(const SuraPlaybackState()) {
    _playback = PlaybackController(
      audioPlayerService: audioPlayerService,
      // Per reciter: two reciters both have a sura 2.
      owner: 'reciter_${reciter.id}',
    );
    _sub = _playback.statusStream.listen((status) {
      if (!isClosed) {
        emit(
          state.copyWith(
            currentSuraId: status.currentId,
            isPlaying: status.isPlaying,
          ),
        );
      }
    });
  }

  Future<void> toggle(int sura) async {
    final suraId = sura.toString();

    // Tapping the current sura toggles pause/resume.
    if (_playback.isCurrent(suraId)) {
      return _tell(await _playback.togglePause());
    }

    final queue = await _queue();
    final start = queue.indexWhere((item) => item.id == suraId);
    if (start < 0) {
      return _say(
        "You're offline. Download this sura to play it without a "
        'connection.',
      );
    }
    _tell(await _playback.toggle(queue, index: start));
  }

  /// The reciter's suras in order: a downloaded file where there is one (it
  /// plays without a connection), otherwise the stream — but only when
  /// online, so an offline queue holds just what is on the device.
  Future<List<PlaybackItem>> _queue() async {
    final online = await connectivityService.isConnected;
    final queue = <PlaybackItem>[];
    for (final sura in reciter.surahList) {
      final suraId = sura.toString();
      final downloaded = await findDownloadedFile(
        DownloadKey(reciterId: reciter.id.toString(), suraId: suraId),
      );
      final path = downloaded.getOrElse(() => null);
      if (path == null && !online) continue;
      queue.add(PlaybackItem(
        id: suraId,
        title: SuraNames.audioTitle(sura),
        subtitle: reciter.name,
        uri: path ?? reciter.audioUrlFor(sura),
        isFile: path != null,
      ));
    }
    return queue;
  }

  void _tell(PlayOutcome outcome) {
    final message = outcome.message;
    if (message != null) _say(message);
  }

  void _say(String message) {
    if (!isClosed) emit(state.copyWith(notice: state.notice.next(message)));
  }

  @override
  Future<void> close() {
    _sub?.cancel();
    // The audio carries on in the background: leaving the list is not a
    // request to stop.
    return super.close();
  }
}
