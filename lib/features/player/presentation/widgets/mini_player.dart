import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/service_locator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/notice_listener.dart';
import '../cubit/now_playing_cubit.dart';
import '../pages/player_view.dart';

/// A bar over the bottom of a screen while something plays — a sura, a
/// downloaded file, a radio station — whichever screen started it. Tapping it
/// opens the full player. Takes no room when nothing is loaded.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => NowPlayingCubit(audioPlayerService: sl()),
      child: const MiniPlayerBar(),
    );
  }
}

/// The bar itself, over a [NowPlayingCubit] provided above it.
class MiniPlayerBar extends StatelessWidget {
  const MiniPlayerBar({super.key});

  @override
  Widget build(BuildContext context) {
    return NoticeListener<NowPlayingCubit, NowPlayingState>(
      noticeOf: (state) => state.notice,
      child: BlocBuilder<NowPlayingCubit, NowPlayingState>(
        buildWhen: (a, b) => a.status != b.status,
        builder: (context, state) {
          final status = state.status;
          final track = status.track;
          if (track == null) return const SizedBox.shrink();
          final cubit = context.read<NowPlayingCubit>();
          final theme = Theme.of(context).textTheme;

          return Material(
            key: const Key('mini-player'),
            color: AppColors.backgroundColor,
            child: InkWell(
              onTap: () => Navigator.of(context).pushNamed(PlayerView.routeName),
              child: Container(
                decoration: const BoxDecoration(
                  border: Border(
                    top: BorderSide(color: AppColors.primaryColor, width: 1),
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(8, 4, 4, 4),
                child: Row(
                  children: [
                    _PlayPause(
                      isPlaying: status.isPlaying,
                      isBuffering: status.isBuffering,
                      onPressed: cubit.togglePause,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            track.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.titleMedium!.copyWith(
                              color: AppColors.primaryColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (track.subtitle.isNotEmpty)
                            Text(
                              track.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.bodySmall!.copyWith(
                                color: AppColors.textColor,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (status.hasNext)
                      IconButton(
                        tooltip: 'Next',
                        icon: const Icon(Icons.skip_next),
                        color: AppColors.primaryColor,
                        onPressed: cubit.skipToNext,
                      ),
                    IconButton(
                      tooltip: 'Stop',
                      icon: const Icon(Icons.close),
                      color: AppColors.primaryColor,
                      onPressed: cubit.stop,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PlayPause extends StatelessWidget {
  final bool isPlaying;
  final bool isBuffering;
  final VoidCallback onPressed;

  const _PlayPause({
    required this.isPlaying,
    required this.isBuffering,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 44,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (isBuffering)
            const SizedBox.square(
              dimension: 40,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primaryColor,
              ),
            ),
          IconButton(
            tooltip: isPlaying ? 'Pause' : 'Play',
            padding: EdgeInsets.zero,
            icon: Icon(
              isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill,
              size: 36,
            ),
            color: AppColors.primaryColor,
            onPressed: onPressed,
          ),
        ],
      ),
    );
  }
}
