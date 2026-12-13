part of 'now_playing_cubit.dart';

class NowPlayingState extends Equatable {
  final AudioStatus status;

  /// A one-shot message (the adhan is playing, the stream failed).
  final UiNotice notice;

  const NowPlayingState({
    this.status = const AudioStatus(),
    this.notice = const UiNotice.none(),
  });

  NowPlayingState copyWith({AudioStatus? status, UiNotice? notice}) {
    return NowPlayingState(
      status: status ?? this.status,
      notice: notice ?? this.notice,
    );
  }

  @override
  List<Object?> get props => [status, notice];
}
