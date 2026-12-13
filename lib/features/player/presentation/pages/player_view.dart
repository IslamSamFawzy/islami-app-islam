import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/service_locator.dart';
import '../../../../core/gen/assets.gen.dart';
import '../../../../core/services/audio_player_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_background.dart';
import '../../../../core/widgets/notice_listener.dart';
import '../cubit/now_playing_cubit.dart';
import '../cubit/player_progress_cubit.dart';

/// The full player: what is playing, a seek bar, previous / play / next, stop,
/// and the queue. Opened from the mini-player; closes itself when playback
/// stops.
class PlayerView extends StatelessWidget {
  static const String routeName = '/player';

  const PlayerView({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => NowPlayingCubit(audioPlayerService: sl()),
        ),
        BlocProvider(
          create: (_) => PlayerProgressCubit(audioPlayerService: sl()),
        ),
      ],
      child: const PlayerBody(),
    );
  }
}

/// The screen's content, over the cubits [PlayerView] provides.
class PlayerBody extends StatelessWidget {
  const PlayerBody({super.key});

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      image: Assets.images.radioBackground,
      title: 'Now playing',
      child: NoticeListener<NowPlayingCubit, NowPlayingState>(
        noticeOf: (state) => state.notice,
        child: BlocConsumer<NowPlayingCubit, NowPlayingState>(
          listenWhen: (a, b) => !a.status.isEmpty && b.status.isEmpty,
          // Stopped (here, from the notification, or the queue ended).
          listener: (context, _) => Navigator.of(context).maybePop(),
          buildWhen: (a, b) => a.status != b.status,
          builder: (context, state) {
            final status = state.status;
            final track = status.track;
            if (track == null) return const SizedBox.shrink();
            return Column(
              children: [
                _TrackHeader(track: track),
                if (track.isLive)
                  const _LiveBadge()
                else
                  const _SeekBar(),
                _Controls(status: status),
                const Divider(color: AppColors.primaryColor, height: 24),
                Expanded(child: _Queue(status: status)),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TrackHeader extends StatelessWidget {
  final AudioTrack track;

  const _TrackHeader({required this.track});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      child: Column(
        children: [
          Text(
            track.title,
            key: const Key('player-title'),
            textAlign: TextAlign.center,
            style: theme.headlineSmall!.copyWith(
              color: AppColors.primaryColor,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (track.subtitle.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              track.subtitle,
              textAlign: TextAlign.center,
              style: theme.titleMedium!.copyWith(color: AppColors.textColor),
            ),
          ],
        ],
      ),
    );
  }
}

class _LiveBadge extends StatelessWidget {
  const _LiveBadge();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.primaryColor),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Text(
          'LIVE',
          style: TextStyle(
            color: AppColors.primaryColor,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

class _SeekBar extends StatelessWidget {
  const _SeekBar();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PlayerProgressCubit, AudioProgress>(
      builder: (context, progress) {
        final total = progress.duration ?? Duration.zero;
        final max = total.inMilliseconds.toDouble();
        final value =
            progress.position.inMilliseconds.clamp(0, max).toDouble();
        final style = Theme.of(context)
            .textTheme
            .bodySmall!
            .copyWith(color: AppColors.textColor);
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              Slider(
                key: const Key('player-seek'),
                min: 0,
                max: max > 0 ? max : 1,
                value: max > 0 ? value : 0,
                activeColor: AppColors.primaryColor,
                inactiveColor: AppColors.primaryColor.withValues(alpha: 0.3),
                onChanged: max > 0
                    ? (ms) => context.read<PlayerProgressCubit>().seek(
                          Duration(milliseconds: ms.round()),
                        )
                    : null,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(formatPlaybackTime(progress.position), style: style),
                    Text(
                      progress.duration == null
                          ? '--:--'
                          : formatPlaybackTime(total),
                      style: style,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Controls extends StatelessWidget {
  final AudioStatus status;

  const _Controls({required this.status});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<NowPlayingCubit>();
    final live = status.track?.isLive ?? false;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          tooltip: 'Stop',
          iconSize: 32,
          color: AppColors.primaryColor,
          icon: const Icon(Icons.stop_circle_outlined),
          onPressed: cubit.stop,
        ),
        if (!live)
          IconButton(
            tooltip: 'Previous',
            iconSize: 40,
            color: AppColors.primaryColor,
            icon: const Icon(Icons.skip_previous),
            onPressed: cubit.skipToPrevious,
          ),
        SizedBox.square(
          dimension: 80,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (status.isBuffering)
                const SizedBox.square(
                  dimension: 72,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primaryColor,
                  ),
                ),
              IconButton(
                tooltip: status.isPlaying ? 'Pause' : 'Play',
                iconSize: 64,
                padding: EdgeInsets.zero,
                color: AppColors.primaryColor,
                icon: Icon(
                  status.isPlaying
                      ? Icons.pause_circle_filled
                      : Icons.play_circle_fill,
                ),
                onPressed: cubit.togglePause,
              ),
            ],
          ),
        ),
        if (!live)
          IconButton(
            tooltip: 'Next',
            iconSize: 40,
            color: AppColors.primaryColor,
            icon: const Icon(Icons.skip_next),
            onPressed: status.hasNext ? cubit.skipToNext : null,
          ),
        // Balances the Stop button so play/pause stays centred.
        const SizedBox(width: 48),
      ],
    );
  }
}

class _Queue extends StatefulWidget {
  final AudioStatus status;

  const _Queue({required this.status});

  @override
  State<_Queue> createState() => _QueueState();
}

class _QueueState extends State<_Queue> {
  static const _rowHeight = 56.0;
  late final ScrollController _scroll = ScrollController(
    initialScrollOffset: _offsetFor(widget.status.index),
  );

  static double _offsetFor(int index) =>
      index <= 1 ? 0 : (index - 1) * _rowHeight;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final status = widget.status;
    final theme = Theme.of(context).textTheme;
    return ListView.builder(
      key: const Key('player-queue'),
      controller: _scroll,
      itemExtent: _rowHeight,
      itemCount: status.queue.length,
      itemBuilder: (context, index) {
        final track = status.queue[index];
        final current = index == status.index;
        return ListTile(
          dense: true,
          selected: current,
          leading: Icon(
            current ? Icons.graphic_eq : Icons.music_note_outlined,
            color: AppColors.primaryColor,
          ),
          title: Text(
            track.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.titleMedium!.copyWith(
              color: current ? AppColors.primaryColor : AppColors.textColor,
              fontWeight: current ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          trailing: track.isFile
              ? const Icon(
                  Icons.download_done,
                  size: 18,
                  color: AppColors.primaryColor,
                )
              : null,
          onTap: current
              ? null
              : () => context.read<NowPlayingCubit>().skipToIndex(index),
        );
      },
    );
  }
}
