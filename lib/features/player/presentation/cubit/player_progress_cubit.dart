import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/services/audio_player_service.dart';

/// The seek bar's position, a few times a second, for as long as the full
/// player is open.
class PlayerProgressCubit extends Cubit<AudioProgress> {
  final AudioPlayerService audioPlayerService;
  StreamSubscription<AudioProgress>? _sub;

  PlayerProgressCubit({required this.audioPlayerService})
      : super(audioPlayerService.progress) {
    _sub = audioPlayerService.progressStream.listen((progress) {
      if (!isClosed) emit(progress);
    });
  }

  Future<void> seek(Duration position) async {
    emit(AudioProgress(
      position: position,
      buffered: state.buffered,
      duration: state.duration,
    ));
    await audioPlayerService.seek(position);
  }

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}
