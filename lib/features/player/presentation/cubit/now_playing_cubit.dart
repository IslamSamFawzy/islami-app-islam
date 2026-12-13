import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/presentation/playback_controller.dart';
import '../../../../core/presentation/ui_notice.dart';
import '../../../../core/services/audio_player_service.dart';

part 'now_playing_state.dart';

/// Whatever the app-wide player is on, whoever started it, with its controls:
/// what the mini-player and the full player show. It owns nothing — the
/// player keeps going when this closes.
class NowPlayingCubit extends Cubit<NowPlayingState> {
  final AudioPlayerService audioPlayerService;
  StreamSubscription<AudioStatus>? _sub;

  NowPlayingCubit({required this.audioPlayerService})
      : super(NowPlayingState(status: audioPlayerService.status)) {
    _sub = audioPlayerService.statusStream.listen((status) {
      if (!isClosed) emit(state.copyWith(status: status));
    });
  }

  Future<void> togglePause() async =>
      _tell(await audioPlayerService.togglePause());

  Future<void> skipToNext() => audioPlayerService.skipToNext();

  Future<void> skipToPrevious() => audioPlayerService.skipToPrevious();

  Future<void> skipToIndex(int index) => audioPlayerService.skipToIndex(index);

  Future<void> stop() => audioPlayerService.stop();

  void _tell(PlayOutcome outcome) {
    final message = outcome.message;
    if (message != null && !isClosed) {
      emit(state.copyWith(notice: state.notice.next(message)));
    }
  }

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}
